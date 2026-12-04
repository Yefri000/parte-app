import 'package:sqflite/sqflite.dart';

import '../models/estudiante.dart';
import '../utils/app_exception.dart';
import '../utils/text_utils.dart';
import 'data_bus.dart';

class EstudianteRepository {
  EstudianteRepository(this._db, this._bus);

  final Database _db;
  final DataBus _bus;

  Future<List<Estudiante>> listarPorGrupo(int grupoId) async {
    final rows = await _db.query(
      'estudiantes',
      where: 'grupo_id = ?',
      whereArgs: [grupoId],
      orderBy: 'nombre_norm',
    );
    return rows.map(Estudiante.fromMap).toList();
  }

  Future<int> contarActivos() async =>
      Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM estudiantes WHERE activo = 1'),
      ) ??
      0;

  Future<int> crear({
    required String nombre,
    required int grupoId,
    bool activo = true,
  }) async {
    final clean = _validar(nombre);
    final id = await _db.transaction((txn) async {
      await _verificarUnico(txn, clean);
      return txn.insert('estudiantes', {
        'nombre': clean,
        'nombre_norm': normalizeKey(clean),
        'grupo_id': grupoId,
        'activo': activo ? 1 : 0,
      });
    });
    _bus.changed();
    return id;
  }

  Future<void> actualizar({
    required int id,
    required String nombre,
    required int grupoId,
    required bool activo,
  }) async {
    final clean = _validar(nombre);
    await _db.transaction((txn) async {
      await _verificarUnico(txn, clean, exceptId: id);
      await txn.update(
        'estudiantes',
        {
          'nombre': clean,
          'nombre_norm': normalizeKey(clean),
          'grupo_id': grupoId,
          'activo': activo ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    _bus.changed();
  }

  /// Elimina al estudiante del padrón. Los partes anteriores conservan su
  /// nombre gracias a las copias históricas.
  Future<void> eliminar(int id) async {
    await _db.delete('estudiantes', where: 'id = ?', whereArgs: [id]);
    _bus.changed();
  }

  String _validar(String nombre) {
    final clean = cleanName(nombre);
    if (clean.length < 2) {
      throw const AppException('Escriba el nombre completo del estudiante.');
    }
    return clean;
  }

  Future<void> _verificarUnico(
    DatabaseExecutor txn,
    String nombre, {
    int? exceptId,
  }) async {
    final rows = await txn.rawQuery(
      '''
      SELECT g.nombre AS grupo FROM estudiantes e
      JOIN grupos g ON g.id = e.grupo_id
      WHERE e.nombre_norm = ? AND e.id != ?''',
      [normalizeKey(nombre), exceptId ?? -1],
    );
    if (rows.isNotEmpty) {
      throw AppException(
        'Ya existe un estudiante llamado "$nombre" en ${rows.first['grupo']}.',
      );
    }
  }
}
