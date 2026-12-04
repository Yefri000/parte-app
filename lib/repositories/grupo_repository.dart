import 'package:sqflite/sqflite.dart';

import '../models/grupo.dart';
import '../utils/app_exception.dart';
import '../utils/text_utils.dart';
import '../utils/year_label.dart';
import 'data_bus.dart';

class GrupoRepository {
  GrupoRepository(this._db, this._bus);

  final Database _db;
  final DataBus _bus;

  Future<List<Grupo>> listar() async {
    final rows = await _db.rawQuery('''
      SELECT g.id, g.nombre, g.orden,
             COUNT(e.id) AS total,
             COALESCE(SUM(e.activo), 0) AS activos
      FROM grupos g
      LEFT JOIN estudiantes e ON e.grupo_id = g.id
      GROUP BY g.id
      ORDER BY g.orden, g.id''');
    return rows.map(Grupo.fromMap).toList();
  }

  Future<int> contar() async =>
      Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM grupos'),
      ) ??
      0;

  Future<int> crear(String nombre) async {
    final clean = _validar(nombre);
    final id = await _db.transaction((txn) async {
      await _verificarUnico(txn, clean);
      return insertar(txn, clean);
    });
    _bus.changed();
    return id;
  }

  /// Inserta un grupo calculando su orden. Usado también por la importación.
  static Future<int> insertar(DatabaseExecutor txn, String nombre) async {
    final orden = await _ordenPara(txn, nombre);
    return txn.insert('grupos', {
      'nombre': nombre,
      'nombre_norm': normalizeKey(nombre),
      'orden': orden,
    });
  }

  /// Los años reconocibles ("Tercer año") se ubican en su posición natural;
  /// el resto se agrega al final.
  static Future<int> _ordenPara(DatabaseExecutor txn, String nombre) async {
    final max =
        Sqflite.firstIntValue(
          await txn.rawQuery('SELECT MAX(orden) FROM grupos'),
        ) ??
        -1;
    final year = yearNumberOf(nombre);
    if (year == null) return max + 1;
    // Desplaza los grupos posteriores para mantener un orden coherente.
    final rows = await txn.query(
      'grupos',
      columns: ['id', 'nombre', 'orden'],
      orderBy: 'orden, id',
    );
    var insertAt = rows.length;
    for (var i = 0; i < rows.length; i++) {
      final otherYear = yearNumberOf(rows[i]['nombre'] as String);
      if (otherYear == null || otherYear > year) {
        insertAt = i;
        break;
      }
    }
    for (var i = 0; i < rows.length; i++) {
      final newOrder = i < insertAt ? i : i + 1;
      if (rows[i]['orden'] != newOrder) {
        await txn.update(
          'grupos',
          {'orden': newOrder},
          where: 'id = ?',
          whereArgs: [rows[i]['id']],
        );
      }
    }
    return insertAt;
  }

  Future<void> renombrar(int id, String nombre) async {
    final clean = _validar(nombre);
    await _db.transaction((txn) async {
      await _verificarUnico(txn, clean, exceptId: id);
      await txn.update(
        'grupos',
        {'nombre': clean, 'nombre_norm': normalizeKey(clean)},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    _bus.changed();
  }

  Future<void> eliminar(int id) async {
    await _db.transaction((txn) async {
      final count =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM estudiantes WHERE grupo_id = ?',
              [id],
            ),
          ) ??
          0;
      if (count > 0) {
        throw const AppException(
          'Solo se pueden eliminar grupos sin estudiantes.',
        );
      }
      await txn.delete('grupos', where: 'id = ?', whereArgs: [id]);
    });
    _bus.changed();
  }

  /// Guarda el orden indicado por la lista de ids.
  Future<void> reordenar(List<int> ids) async {
    await _db.transaction((txn) async {
      for (var i = 0; i < ids.length; i++) {
        await txn.update(
          'grupos',
          {'orden': i},
          where: 'id = ?',
          whereArgs: [ids[i]],
        );
      }
    });
    _bus.changed();
  }

  String _validar(String nombre) {
    final clean = cleanName(nombre);
    if (clean.isEmpty) {
      throw const AppException('El nombre del grupo es obligatorio.');
    }
    return clean;
  }

  Future<void> _verificarUnico(
    DatabaseExecutor txn,
    String nombre, {
    int? exceptId,
  }) async {
    final rows = await txn.query(
      'grupos',
      columns: ['id'],
      where: 'nombre_norm = ? AND id != ?',
      whereArgs: [normalizeKey(nombre), exceptId ?? -1],
    );
    if (rows.isNotEmpty) {
      throw AppException('Ya existe un grupo llamado "$nombre".');
    }
  }
}
