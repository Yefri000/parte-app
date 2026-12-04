import 'package:sqflite/sqflite.dart';

import '../repositories/data_bus.dart';
import '../repositories/grupo_repository.dart';
import '../utils/text_utils.dart';
import 'excel_parser.dart';

/// Registro del archivo que ya existe en el padrón con datos distintos.
class ConflictoImportacion {
  const ConflictoImportacion({
    required this.nombreArchivo,
    required this.detalle,
  });
  final String nombreArchivo;

  /// Descripción breve de la diferencia ("Segundo año → Tercer año").
  final String detalle;
}

/// Resumen de lo que hará la importación, para confirmar antes de guardar.
class PlanImportacion {
  PlanImportacion({
    required this.archivo,
    required this.estudiantesNuevos,
    required this.estudiantesSinCambios,
    required this.estudiantesConflicto,
    required this.gruposNuevos,
    required this.oficialesNuevos,
    required this.oficialesSinCambios,
    required this.oficialesConflicto,
  });

  final ArchivoImportacion archivo;
  final int estudiantesNuevos;
  final int estudiantesSinCambios;
  final List<ConflictoImportacion> estudiantesConflicto;
  final List<String> gruposNuevos;
  final int oficialesNuevos;
  final int oficialesSinCambios;
  final List<ConflictoImportacion> oficialesConflicto;

  bool get hayConflictos =>
      estudiantesConflicto.isNotEmpty || oficialesConflicto.isNotEmpty;
}

class ResultadoImportacion {
  const ResultadoImportacion({
    required this.estudiantesCreados,
    required this.estudiantesActualizados,
    required this.gruposCreados,
    required this.oficialesCreados,
    required this.oficialesActualizados,
    required this.omitidos,
  });

  final int estudiantesCreados;
  final int estudiantesActualizados;
  final int gruposCreados;
  final int oficialesCreados;
  final int oficialesActualizados;
  final int omitidos;
}

class ExcelImportService {
  ExcelImportService(this._db, this._bus);

  final Database _db;
  final DataBus _bus;

  ArchivoImportacion leer(List<int> bytes) => ExcelParser.parse(bytes);

  /// Compara el archivo con el padrón actual sin modificar nada.
  Future<PlanImportacion> planificar(ArchivoImportacion archivo) async {
    final grupos = await _gruposPorClave(_db);
    final estudiantes = await _db.rawQuery('''
      SELECT e.nombre, e.nombre_norm, e.activo, e.grupo_id, g.nombre AS grupo
      FROM estudiantes e JOIN grupos g ON g.id = e.grupo_id''');
    final porNombre = {
      for (final e in estudiantes) e['nombre_norm'] as String: e,
    };

    var nuevos = 0, sinCambios = 0;
    final conflictos = <ConflictoImportacion>[];
    final gruposNuevos = <String, String>{};
    for (final fila in archivo.estudiantes) {
      final grupoKey = normalizeKey(fila.grupo);
      if (!grupos.containsKey(grupoKey)) {
        gruposNuevos.putIfAbsent(grupoKey, () => fila.grupo);
      }
      final existente = porNombre[normalizeKey(fila.nombre)];
      if (existente == null) {
        nuevos++;
        continue;
      }
      final diferencias = <String>[];
      final grupoActual = existente['grupo'] as String;
      if (normalizeKey(grupoActual) != grupoKey) {
        diferencias.add('$grupoActual → ${fila.grupo}');
      }
      if (existente['nombre'] != fila.nombre) {
        diferencias.add('nombre escrito como "${existente['nombre']}"');
      }
      if (existente['activo'] == 0) diferencias.add('estaba inactivo');
      if (diferencias.isEmpty) {
        sinCambios++;
      } else {
        conflictos.add(
          ConflictoImportacion(
            nombreArchivo: fila.nombre,
            detalle: diferencias.join(' · '),
          ),
        );
      }
    }

    final oficiales = await _db.query('oficiales');
    final oficialesPorNombre = {
      for (final o in oficiales) o['nombre_norm'] as String: o,
    };
    var oficialesNuevos = 0, oficialesSinCambios = 0;
    final oficialesConflicto = <ConflictoImportacion>[];
    for (final fila in archivo.oficiales) {
      final existente = oficialesPorNombre[normalizeKey(fila.nombre)];
      if (existente == null) {
        oficialesNuevos++;
        continue;
      }
      final diferencias = <String>[];
      if (existente['nombre'] != fila.nombre) {
        diferencias.add('escrito como "${existente['nombre']}"');
      }
      if (existente['activo'] == 0) diferencias.add('estaba inactivo');
      if (diferencias.isEmpty) {
        oficialesSinCambios++;
      } else {
        oficialesConflicto.add(
          ConflictoImportacion(
            nombreArchivo: fila.nombre,
            detalle: diferencias.join(' · '),
          ),
        );
      }
    }

    return PlanImportacion(
      archivo: archivo,
      estudiantesNuevos: nuevos,
      estudiantesSinCambios: sinCambios,
      estudiantesConflicto: conflictos,
      gruposNuevos: gruposNuevos.values.toList(),
      oficialesNuevos: oficialesNuevos,
      oficialesSinCambios: oficialesSinCambios,
      oficialesConflicto: oficialesConflicto,
    );
  }

  /// Guarda el archivo en una única transacción: si algo falla no queda
  /// ningún dato a medias. Con [actualizarExistentes] los registros que ya
  /// existen toman los datos del archivo; si no, se conservan como están.
  Future<ResultadoImportacion> aplicar(
    ArchivoImportacion archivo, {
    required bool actualizarExistentes,
  }) async {
    final resultado = await _db.transaction((txn) async {
      final grupos = await _gruposPorClave(txn);
      var creados = 0, actualizados = 0, gruposCreados = 0, omitidos = 0;

      Future<int> grupoId(String nombre) async {
        final key = normalizeKey(nombre);
        final id = grupos[key];
        if (id != null) return id;
        final nuevo = await GrupoRepository.insertar(txn, nombre);
        grupos[key] = nuevo;
        gruposCreados++;
        return nuevo;
      }

      for (final fila in archivo.estudiantes) {
        final key = normalizeKey(fila.nombre);
        final rows = await txn.query(
          'estudiantes',
          where: 'nombre_norm = ?',
          whereArgs: [key],
        );
        if (rows.isEmpty) {
          await txn.insert('estudiantes', {
            'nombre': fila.nombre,
            'nombre_norm': key,
            'grupo_id': await grupoId(fila.grupo),
            'activo': 1,
          });
          creados++;
          continue;
        }
        final e = rows.first;
        final gid = await grupoId(fila.grupo);
        final igual =
            e['nombre'] == fila.nombre &&
            e['grupo_id'] == gid &&
            e['activo'] == 1;
        if (igual) continue;
        if (!actualizarExistentes) {
          omitidos++;
          continue;
        }
        await txn.update(
          'estudiantes',
          {'nombre': fila.nombre, 'grupo_id': gid, 'activo': 1},
          where: 'id = ?',
          whereArgs: [e['id']],
        );
        actualizados++;
      }

      var oficialesCreados = 0, oficialesActualizados = 0;
      for (final fila in archivo.oficiales) {
        final key = normalizeKey(fila.nombre);
        final rows = await txn.query(
          'oficiales',
          where: 'nombre_norm = ?',
          whereArgs: [key],
        );
        if (rows.isEmpty) {
          await txn.insert('oficiales', {
            'nombre': fila.nombre,
            'nombre_norm': key,
            'activo': 1,
          });
          oficialesCreados++;
          continue;
        }
        final o = rows.first;
        if (o['nombre'] == fila.nombre && o['activo'] == 1) continue;
        if (!actualizarExistentes) {
          omitidos++;
          continue;
        }
        await txn.update(
          'oficiales',
          {'nombre': fila.nombre, 'activo': 1},
          where: 'id = ?',
          whereArgs: [o['id']],
        );
        oficialesActualizados++;
      }

      return ResultadoImportacion(
        estudiantesCreados: creados,
        estudiantesActualizados: actualizados,
        gruposCreados: gruposCreados,
        oficialesCreados: oficialesCreados,
        oficialesActualizados: oficialesActualizados,
        omitidos: omitidos,
      );
    });
    _bus.changed();
    return resultado;
  }

  static Future<Map<String, int>> _gruposPorClave(DatabaseExecutor db) async {
    final rows = await db.query('grupos', columns: ['id', 'nombre_norm']);
    return {for (final g in rows) g['nombre_norm'] as String: g['id'] as int};
  }
}
