import 'package:sqflite/sqflite.dart';

import '../models/oficial.dart';
import '../models/parte.dart';
import '../models/parte_totales.dart';
import '../models/situacion.dart';
import '../services/parte_calculator.dart';
import '../utils/app_exception.dart';
import 'data_bus.dart';

typedef Clock = DateTime Function();

/// Gestiona los partes y su detalle. Cada cambio se guarda al instante
/// dentro de una transacción y recalcula los indicadores.
class ParteRepository {
  ParteRepository(this._db, this._bus, {Clock? clock})
    : _now = clock ?? DateTime.now;

  final Database _db;
  final DataBus _bus;
  final Clock _now;

  /// Días que se conservan los partes en el historial.
  static const diasRetencion = 14;

  int get _nowMs => _now().millisecondsSinceEpoch;

  // ---------------------------------------------------------------- lectura

  Future<Parte?> obtener(int id) async {
    final rows = await _db.query('partes', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Parte.fromMap(rows.first);
  }

  /// Parte en curso (no generado), si existe.
  Future<Parte?> borradorActual() async {
    final rows = await _db.query(
      'partes',
      where: 'estado = ?',
      whereArgs: [EstadoParte.borrador.dbValue],
      orderBy: 'fecha_creacion DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : Parte.fromMap(rows.first);
  }

  /// Último parte generado.
  Future<Parte?> ultimoGenerado() async {
    final rows = await _db.query(
      'partes',
      where: 'estado = ?',
      whereArgs: [EstadoParte.generado.dbValue],
      orderBy: 'fecha_creacion DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : Parte.fromMap(rows.first);
  }

  /// Partes de los últimos [diasRetencion] días, del más reciente al más antiguo.
  Future<List<Parte>> historial() async {
    final rows = await _db.query(
      'partes',
      where: 'fecha_creacion >= ?',
      whereArgs: [_limiteRetencion()],
      orderBy: 'fecha_creacion DESC',
    );
    return rows.map(Parte.fromMap).toList();
  }

  Future<List<DetalleParte>> detalles(int parteId) async {
    final rows = await _db.query(
      'detalle_parte',
      where: 'parte_id = ?',
      whereArgs: [parteId],
      orderBy: 'orden_grupo_snapshot, nombre_grupo_snapshot, nombre_estudiante_snapshot',
    );
    return rows.map(DetalleParte.fromMap).toList();
  }

  // ---------------------------------------------------------------- escritura

  /// Crea un nuevo parte en curso con una copia del padrón activo.
  Future<int> crearBorrador({
    required Oficial oficial,
    required String nombreControlador,
  }) async {
    final id = await _db.transaction((txn) async {
      final activos =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM estudiantes WHERE activo = 1',
            ),
          ) ??
          0;
      if (activos == 0) {
        throw const AppException(
          'No hay estudiantes activos registrados. Cargue los datos en Configuración.',
        );
      }
      final now = _nowMs;
      final parteId = await txn.insert('partes', {
        'fecha_creacion': now,
        'fecha_modificacion': now,
        'estado': EstadoParte.borrador.dbValue,
        'oficial_id': oficial.id,
        'nombre_oficial_snapshot': oficial.nombre,
        'nombre_controlador_snapshot': nombreControlador,
        ...ParteTotales.zero.toMap(),
      });
      await _sincronizar(txn, parteId);
      await _recalcular(txn, parteId);
      return parteId;
    });
    _bus.changed();
    return id;
  }

  /// Actualiza el parte en curso con los cambios del padrón (altas, bajas y
  /// correcciones de nombres). Los partes generados no se modifican.
  Future<void> sincronizarBorrador(int parteId) async {
    final changed = await _db.transaction((txn) async {
      final parte = await txn.query(
        'partes',
        columns: ['estado'],
        where: 'id = ?',
        whereArgs: [parteId],
      );
      if (parte.isEmpty ||
          parte.first['estado'] != EstadoParte.borrador.dbValue) {
        return false;
      }
      final changes = await _sincronizar(txn, parteId);
      if (changes) await _recalcular(txn, parteId);
      return changes;
    });
    if (changed) _bus.changed();
  }

  Future<bool> _sincronizar(Transaction txn, int parteId) async {
    var changes = 0;
    // Quita estudiantes eliminados o dados de baja.
    changes += await txn.rawDelete(
      '''
      DELETE FROM detalle_parte
      WHERE parte_id = ?
        AND (estudiante_id IS NULL
             OR estudiante_id NOT IN (SELECT id FROM estudiantes WHERE activo = 1))''',
      [parteId],
    );
    // Actualiza nombres y grupos.
    changes += await txn.rawUpdate(
      '''
      UPDATE detalle_parte SET
        nombre_estudiante_snapshot = (SELECT e.nombre FROM estudiantes e WHERE e.id = detalle_parte.estudiante_id),
        nombre_grupo_snapshot = (SELECT g.nombre FROM estudiantes e JOIN grupos g ON g.id = e.grupo_id WHERE e.id = detalle_parte.estudiante_id),
        orden_grupo_snapshot = (SELECT g.orden FROM estudiantes e JOIN grupos g ON g.id = e.grupo_id WHERE e.id = detalle_parte.estudiante_id)
      WHERE parte_id = ?
        AND EXISTS (
          SELECT 1 FROM estudiantes e JOIN grupos g ON g.id = e.grupo_id
          WHERE e.id = detalle_parte.estudiante_id
            AND (e.nombre != detalle_parte.nombre_estudiante_snapshot
                 OR g.nombre != detalle_parte.nombre_grupo_snapshot
                 OR g.orden != detalle_parte.orden_grupo_snapshot))''',
      [parteId],
    );
    // Agrega estudiantes nuevos.
    const faltantes = '''
      FROM estudiantes e JOIN grupos g ON g.id = e.grupo_id
      WHERE e.activo = 1
        AND e.id NOT IN (SELECT estudiante_id FROM detalle_parte
                         WHERE parte_id = ? AND estudiante_id IS NOT NULL)''';
    final nuevos =
        Sqflite.firstIntValue(
          await txn.rawQuery('SELECT COUNT(*) $faltantes', [parteId]),
        ) ??
        0;
    if (nuevos > 0) {
      await txn.rawInsert(
        '''
        INSERT INTO detalle_parte (parte_id, estudiante_id, nombre_estudiante_snapshot,
                                   nombre_grupo_snapshot, orden_grupo_snapshot, situacion)
        SELECT ?, e.id, e.nombre, g.nombre, g.orden, 'FORMA' $faltantes''',
        [parteId, parteId],
      );
    }
    return changes + nuevos > 0;
  }

  /// Marca (o desmarca con [Situacion.forma]) la situación de un estudiante.
  /// Devuelve los indicadores recalculados.
  Future<ParteTotales> marcar(int detalleId, Situacion situacion) async {
    final totales = await _db.transaction((txn) async {
      final rows = await txn.query(
        'detalle_parte',
        columns: ['parte_id'],
        where: 'id = ?',
        whereArgs: [detalleId],
      );
      if (rows.isEmpty) {
        throw const AppException(
          'El estudiante ya no forma parte de este parte.',
        );
      }
      final parteId = rows.first['parte_id'] as int;
      await txn.update(
        'detalle_parte',
        {'situacion': situacion.dbValue},
        where: 'id = ?',
        whereArgs: [detalleId],
      );
      return _recalcular(txn, parteId);
    });
    _bus.changed();
    return totales;
  }

  Future<void> cambiarOficial(int parteId, Oficial oficial) async {
    await _db.update(
      'partes',
      {
        'oficial_id': oficial.id,
        'nombre_oficial_snapshot': oficial.nombre,
        'fecha_modificacion': _nowMs,
      },
      where: 'id = ?',
      whereArgs: [parteId],
    );
    _bus.changed();
  }

  /// Confirma el parte. Vuelve a validar los cálculos antes de guardar.
  Future<void> marcarGenerado(int parteId) async {
    await _db.transaction((txn) async {
      final totales = await _recalcular(txn, parteId);
      if (!ParteCalculator.isConsistent(totales)) {
        throw const AppException('Los cálculos del parte no son consistentes.');
      }
      await txn.update(
        'partes',
        {'estado': EstadoParte.generado.dbValue},
        where: 'id = ?',
        whereArgs: [parteId],
      );
    });
    _bus.changed();
  }

  Future<void> eliminar(int parteId) async {
    await _db.delete('partes', where: 'id = ?', whereArgs: [parteId]);
    _bus.changed();
  }

  /// Elimina los partes con más de [diasRetencion] días desde su creación.
  /// Solo afecta a partes y su detalle (borrado en cascada).
  Future<int> limpiarAntiguos() async {
    final deleted = await _db.delete(
      'partes',
      where: 'fecha_creacion < ?',
      whereArgs: [_limiteRetencion()],
    );
    if (deleted > 0) _bus.changed();
    return deleted;
  }

  int _limiteRetencion() => _now()
      .subtract(const Duration(days: diasRetencion))
      .millisecondsSinceEpoch;

  Future<ParteTotales> _recalcular(Transaction txn, int parteId) async {
    final rows = await txn.rawQuery(
      '''
      SELECT situacion, COUNT(*) AS n FROM detalle_parte
      WHERE parte_id = ? GROUP BY situacion''',
      [parteId],
    );
    final counts = <Situacion, int>{};
    for (final r in rows) {
      final s = Situacion.fromDb(r['situacion'] as String);
      counts[s] = (counts[s] ?? 0) + (r['n'] as int);
    }
    final efectivo = counts.values.fold(0, (a, b) => a + b);
    final totales = ParteCalculator.fromCounts(
      efectivo: efectivo,
      faltan: counts[Situacion.falta] ?? 0,
      permisos: counts[Situacion.permiso] ?? 0,
      guardias: counts[Situacion.guardia] ?? 0,
    );
    await txn.update(
      'partes',
      {...totales.toMap(), 'fecha_modificacion': _nowMs},
      where: 'id = ?',
      whereArgs: [parteId],
    );
    return totales;
  }
}
