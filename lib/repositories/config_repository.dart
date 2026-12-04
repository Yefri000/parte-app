import 'package:sqflite/sqflite.dart';

import '../utils/app_exception.dart';
import '../utils/text_utils.dart';
import 'data_bus.dart';

class ConfigRepository {
  ConfigRepository(this._db, this._bus);

  final Database _db;
  final DataBus _bus;

  Future<String> nombreControlador() async {
    final rows = await _db.query(
      'configuracion',
      columns: ['nombre_controlador'],
      where: 'id = 1',
    );
    return rows.isEmpty ? '' : rows.first['nombre_controlador'] as String;
  }

  Future<void> guardarNombreControlador(String nombre) async {
    final clean = cleanName(nombre);
    if (clean.length < 2) {
      throw const AppException('Escriba un nombre válido (mínimo 2 letras).');
    }
    await _db.insert('configuracion', {
      'id': 1,
      'nombre_controlador': clean,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _bus.changed();
  }
}
