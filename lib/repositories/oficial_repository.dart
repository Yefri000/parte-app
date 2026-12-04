import 'package:sqflite/sqflite.dart';

import '../models/oficial.dart';
import '../utils/app_exception.dart';
import '../utils/text_utils.dart';
import 'data_bus.dart';

class OficialRepository {
  OficialRepository(this._db, this._bus);

  final Database _db;
  final DataBus _bus;

  Future<List<Oficial>> listar({bool soloActivos = false}) async {
    final rows = await _db.query(
      'oficiales',
      where: soloActivos ? 'activo = 1' : null,
      orderBy: 'nombre_norm',
    );
    return rows.map(Oficial.fromMap).toList();
  }

  Future<int> crear(String nombre, {bool activo = true}) async {
    final clean = _validar(nombre);
    final id = await _db.transaction((txn) async {
      await _verificarUnico(txn, clean);
      return txn.insert('oficiales', {
        'nombre': clean,
        'nombre_norm': normalizeKey(clean),
        'activo': activo ? 1 : 0,
      });
    });
    _bus.changed();
    return id;
  }

  Future<void> actualizar({
    required int id,
    required String nombre,
    required bool activo,
  }) async {
    final clean = _validar(nombre);
    await _db.transaction((txn) async {
      await _verificarUnico(txn, clean, exceptId: id);
      await txn.update(
        'oficiales',
        {
          'nombre': clean,
          'nombre_norm': normalizeKey(clean),
          'activo': activo ? 1 : 0,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    _bus.changed();
  }

  Future<void> eliminar(int id) async {
    await _db.delete('oficiales', where: 'id = ?', whereArgs: [id]);
    _bus.changed();
  }

  String _validar(String nombre) {
    final clean = cleanName(nombre);
    if (clean.length < 2) {
      throw const AppException('Escriba el nombre del oficial.');
    }
    return clean;
  }

  Future<void> _verificarUnico(
    DatabaseExecutor txn,
    String nombre, {
    int? exceptId,
  }) async {
    final rows = await txn.query(
      'oficiales',
      columns: ['id'],
      where: 'nombre_norm = ? AND id != ?',
      whereArgs: [normalizeKey(nombre), exceptId ?? -1],
    );
    if (rows.isNotEmpty) {
      throw AppException('Ya existe el oficial "$nombre".');
    }
  }
}
