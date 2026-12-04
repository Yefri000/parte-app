import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parte/database/app_database.dart';
import 'package:parte/models/oficial.dart';
import 'package:parte/models/parte.dart';
import 'package:parte/models/situacion.dart';
import 'package:parte/repositories/config_repository.dart';
import 'package:parte/repositories/data_bus.dart';
import 'package:parte/repositories/estudiante_repository.dart';
import 'package:parte/repositories/grupo_repository.dart';
import 'package:parte/repositories/oficial_repository.dart';
import 'package:parte/repositories/parte_repository.dart';
import 'package:parte/services/excel_import_service.dart';
import 'package:parte/services/parte_calculator.dart';
import 'package:parte/services/parte_text_builder.dart';
import 'package:parte/utils/app_exception.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Env {
  _Env(this.db, {DateTime Function()? clock}) : bus = DataBus() {
    config = ConfigRepository(db.db, bus);
    grupos = GrupoRepository(db.db, bus);
    estudiantes = EstudianteRepository(db.db, bus);
    oficiales = OficialRepository(db.db, bus);
    partes = ParteRepository(db.db, bus, clock: clock);
    importador = ExcelImportService(db.db, bus);
  }

  final AppDatabase db;
  final DataBus bus;
  late final ConfigRepository config;
  late final GrupoRepository grupos;
  late final EstudianteRepository estudiantes;
  late final OficialRepository oficiales;
  late final ParteRepository partes;
  late final ExcelImportService importador;
}

Future<AppDatabase> _openMemory() => AppDatabase.open(
  factory: databaseFactoryFfiNoIsolate,
  path: inMemoryDatabasePath,
);

List<int> _buildXlsx({
  required List<List<String>> estudiantes,
  required List<List<String>> oficiales,
}) {
  final excel = Excel.createExcel();
  final defaultSheet = excel.getDefaultSheet()!;
  final est = excel['ESTUDIANTES'];
  for (final row in estudiantes) {
    est.appendRow(row.map((c) => TextCellValue(c)).toList());
  }
  final ofi = excel['OFICIALES'];
  for (final row in oficiales) {
    ofi.appendRow(row.map((c) => TextCellValue(c)).toList());
  }
  excel.delete(defaultSheet);
  return excel.encode()!;
}

void main() {
  sqfliteFfiInit();

  late _Env env;
  var now = DateTime(2026, 12, 3, 7, 30);

  setUp(() async {
    now = DateTime(2026, 12, 3, 7, 30);
    env = _Env(await _openMemory(), clock: () => now);
  });

  tearDown(() => env.db.close());

  test('el nombre del controlador se guarda y valida', () async {
    expect(await env.config.nombreControlador(), '');
    await env.config.guardarNombreControlador('  Sgto.   Ramos ');
    expect(await env.config.nombreControlador(), 'Sgto. Ramos');
    expect(
      () => env.config.guardarNombreControlador(' '),
      throwsA(isA<AppException>()),
    );
  });

  test('los datos sobreviven al cerrar y abrir la base', () async {
    final dir = await Directory.systemTemp.createTemp('parte_test');
    final path = '${dir.path}/persist.db';
    var db = await AppDatabase.open(
      factory: databaseFactoryFfiNoIsolate,
      path: path,
    );
    var e = _Env(db);
    await e.config.guardarNombreControlador('Controlador');
    final g = await e.grupos.crear('Primer año');
    await e.estudiantes.crear(nombre: 'Ana Pérez', grupoId: g);
    await db.close();

    db = await AppDatabase.open(
      factory: databaseFactoryFfiNoIsolate,
      path: path,
    );
    e = _Env(db);
    expect(await e.config.nombreControlador(), 'Controlador');
    expect(await e.estudiantes.contarActivos(), 1);
    await db.close();
    await dir.delete(recursive: true);
  });

  test('actualizar desde v1 convierte "No forma" en falta', () async {
    final dir = await Directory.systemTemp.createTemp('parte_mig');
    final path = '${dir.path}/v1.db';
    var db = await AppDatabase.open(
      factory: databaseFactoryFfiNoIsolate,
      path: path,
    );
    final g = await db.db.insert('grupos', {
      'nombre': 'Primer año',
      'nombre_norm': 'primer ano',
      'orden': 0,
    });
    final parteId = await db.db.insert('partes', {
      'fecha_creacion': 1,
      'fecha_modificacion': 1,
      'estado': 'GENERADO',
      'nombre_oficial_snapshot': 'Cap. A',
      'nombre_controlador_snapshot': 'X',
      'efectivo': 3,
      'guardias': 0,
      'permisos': 0,
      'faltan': 1,
      'asisten': 2,
      'no_forman': 1,
      'forman': 1,
      'total': 3,
    });
    for (final s in ['FALTA', 'NO_FORMA', 'FORMA']) {
      await db.db.insert('detalle_parte', {
        'parte_id': parteId,
        'nombre_estudiante_snapshot': 'Est $s',
        'nombre_grupo_snapshot': 'Primer año',
        'orden_grupo_snapshot': g,
        'situacion': s,
      });
    }
    await db.db.execute('PRAGMA user_version = 1');
    await db.close();

    db = await AppDatabase.open(
      factory: databaseFactoryFfiNoIsolate,
      path: path,
    );
    final e = _Env(db);
    final parte = (await e.partes.obtener(parteId))!;
    expect(parte.totales.faltan, 2);
    expect(parte.totales.forman, 1);
    expect(ParteCalculator.isConsistent(parte.totales), isTrue);
    final det = await e.partes.detalles(parteId);
    expect(det.where((d) => d.situacion == Situacion.falta), hasLength(2));
    final raw = await db.db.rawQuery(
      "SELECT COUNT(*) AS n FROM detalle_parte WHERE situacion = 'NO_FORMA'",
    );
    expect(raw.first['n'], 0);
    await db.close();
    await dir.delete(recursive: true);
  });

  group('grupos y estudiantes', () {
    test('crear, ordenar, renombrar y eliminar grupos', () async {
      final tercero = await env.grupos.crear('Tercer año');
      await env.grupos.crear('Primer año');
      await env.grupos.crear('Especiales');
      await env.grupos.crear('Segundo año');
      final nombres = (await env.grupos.listar()).map((g) => g.nombre).toList();
      expect(nombres, [
        'Primer año',
        'Segundo año',
        'Tercer año',
        'Especiales',
      ]);

      expect(
        () => env.grupos.crear('primer AÑO'),
        throwsA(isA<AppException>()),
      );

      await env.grupos.renombrar(tercero, 'Tercero');
      await env.estudiantes.crear(nombre: 'Luis Soto', grupoId: tercero);
      expect(() => env.grupos.eliminar(tercero), throwsA(isA<AppException>()));

      final ids = (await env.grupos.listar())
          .map((g) => g.id)
          .toList()
          .reversed
          .toList();
      await env.grupos.reordenar(ids);
      expect((await env.grupos.listar()).first.nombre, 'Especiales');

      final especiales = (await env.grupos.listar()).first;
      await env.grupos.eliminar(especiales.id);
      expect(await env.grupos.contar(), 3);
    });

    test('estudiantes: crear, editar, duplicados y eliminar', () async {
      final g1 = await env.grupos.crear('Primer año');
      final g2 = await env.grupos.crear('Segundo año');
      final id = await env.estudiantes.crear(nombre: 'José Núñez', grupoId: g1);
      expect(
        () => env.estudiantes.crear(nombre: 'jose nunez', grupoId: g2),
        throwsA(isA<AppException>()),
      );
      await env.estudiantes.actualizar(
        id: id,
        nombre: 'José Núñez Rojas',
        grupoId: g2,
        activo: false,
      );
      expect(await env.estudiantes.listarPorGrupo(g1), isEmpty);
      final e = (await env.estudiantes.listarPorGrupo(g2)).single;
      expect(e.nombre, 'José Núñez Rojas');
      expect(e.activo, isFalse);
      expect(await env.estudiantes.contarActivos(), 0);
      await env.estudiantes.eliminar(id);
      expect(await env.estudiantes.listarPorGrupo(g2), isEmpty);
    });

    test('oficiales: crear, duplicados, editar, eliminar', () async {
      final id = await env.oficiales.crear('Cap. Juan Pérez');
      expect(
        () => env.oficiales.crear('cap. juan perez'),
        throwsA(isA<AppException>()),
      );
      await env.oficiales.actualizar(
        id: id,
        nombre: 'My. Juan Pérez',
        activo: false,
      );
      expect(await env.oficiales.listar(soloActivos: true), isEmpty);
      expect((await env.oficiales.listar()).single.nombre, 'My. Juan Pérez');
      await env.oficiales.eliminar(id);
      expect(await env.oficiales.listar(), isEmpty);
    });
  });

  group('partes', () {
    late Oficial cap;
    late int g1, g2;

    setUp(() async {
      await env.config.guardarNombreControlador('Sgto. Ramos');
      g1 = await env.grupos.crear('Primer año');
      g2 = await env.grupos.crear('Segundo año');
      for (final n in ['Ana', 'Beto', 'Carla', 'Dante']) {
        await env.estudiantes.crear(nombre: '$n Uno', grupoId: g1);
      }
      for (final n in ['Elena', 'Fabio', 'Gina']) {
        await env.estudiantes.crear(nombre: '$n Dos', grupoId: g2);
      }
      final id = await env.oficiales.crear('Cap. Juan Pérez');
      cap = (await env.oficiales.listar()).firstWhere((o) => o.id == id);
    });

    Future<int> nuevoParte() => env.partes.crearBorrador(
      oficial: cap,
      nombreControlador: 'Sgto. Ramos',
    );

    test('crear borrador copia el padrón activo', () async {
      final id = await nuevoParte();
      final parte = (await env.partes.obtener(id))!;
      expect(parte.esBorrador, isTrue);
      expect(parte.nombreOficial, 'Cap. Juan Pérez');
      expect(parte.totales.efectivo, 7);
      expect(parte.totales.forman, 7);
      expect((await env.partes.borradorActual())!.id, id);
    });

    test('no se puede crear un parte sin estudiantes', () async {
      await env.db.db.update('estudiantes', {'activo': 0});
      await expectLater(
        env.partes.crearBorrador(oficial: cap, nombreControlador: 'X'),
        throwsA(isA<AppException>()),
      );
      expect(await env.partes.borradorActual(), isNull);
    });

    test('marcar, cambiar y desmarcar recalcula al instante', () async {
      final id = await nuevoParte();
      final det = await env.partes.detalles(id);
      expect(det.length, 7);
      var t = await env.partes.marcar(det[0].id, Situacion.falta);
      expect(t.faltan, 1);
      expect(t.forman, 6);
      t = await env.partes.marcar(det[0].id, Situacion.permiso);
      expect(t.faltan, 0);
      expect(t.permisos, 1);
      t = await env.partes.marcar(det[4].id, Situacion.guardia);
      t = await env.partes.marcar(det[5].id, Situacion.falta);
      expect(t.guardias, 1);
      expect(t.faltan, 1);
      expect(t.forman, 4);
      expect(ParteCalculator.isConsistent(t), isTrue);

      t = await env.partes.marcar(det[0].id, Situacion.forma);
      expect(t.permisos, 0);
      expect(t.forman, 5);

      // Las marcaciones de otros grupos se conservan.
      final again = await env.partes.detalles(id);
      expect(
        again.where((d) => d.situacion == Situacion.guardia).single.nombreGrupo,
        'Segundo año',
      );
      expect((await env.partes.obtener(id))!.totales, t);
    });

    test('generar, editar después y compartir texto actualizado', () async {
      final id = await nuevoParte();
      final det = await env.partes.detalles(id);
      await env.partes.marcar(det[0].id, Situacion.falta);
      await env.partes.marcarGenerado(id);
      expect((await env.partes.obtener(id))!.estado, EstadoParte.generado);
      expect(await env.partes.borradorActual(), isNull);
      expect((await env.partes.ultimoGenerado())!.id, id);

      // Editar tras generar.
      await env.partes.marcar(det[6].id, Situacion.guardia);
      final parte = (await env.partes.obtener(id))!;
      expect(parte.totales.guardias, 1);
      final text = ParteTextBuilder.build(
        nombreOficial: parte.nombreOficial,
        totales: parte.totales,
        detalles: await env.partes.detalles(id),
      );
      expect(text, contains('Guardias: 1'));
      expect(text, contains('GUARDIAS\n\n-2do año-\n\nEst. Gina Dos'));
      expect(text, contains('FALTAS\n\n-1er año-\n\nEst. Ana Uno'));
    });

    test('cambiar el capitán de servicio', () async {
      final id = await nuevoParte();
      final otroId = await env.oficiales.crear('Tte. Carlos Mendoza');
      final otro = (await env.oficiales.listar()).firstWhere(
        (o) => o.id == otroId,
      );
      await env.partes.cambiarOficial(id, otro);
      expect(
        (await env.partes.obtener(id))!.nombreOficial,
        'Tte. Carlos Mendoza',
      );
    });

    test('historial conserva nombres aunque cambie el padrón', () async {
      final id = await nuevoParte();
      final det = await env.partes.detalles(id);
      await env.partes.marcar(det[0].id, Situacion.falta);
      await env.partes.marcarGenerado(id);

      final ana = det[0].estudianteId!;
      await env.estudiantes.actualizar(
        id: ana,
        nombre: 'Ana Cambiada',
        grupoId: g2,
        activo: true,
      );
      await env.estudiantes.eliminar(det[1].estudianteId!);
      await env.oficiales.eliminar(cap.id);
      await env.grupos.renombrar(g1, 'Primero');

      final historico = await env.partes.detalles(id);
      expect(historico.length, 7);
      expect(historico.first.nombreEstudiante, 'Ana Uno');
      expect(historico.first.nombreGrupo, 'Primer año');
      expect(historico.where((d) => d.estudianteId == null).length, 1);
      final parte = (await env.partes.obtener(id))!;
      expect(parte.nombreOficial, 'Cap. Juan Pérez');
      expect(parte.oficialId, isNull);
      // Ningún estudiante se borra al eliminar partes.
      await env.partes.eliminar(id);
      expect(await env.estudiantes.contarActivos(), 6);
    });

    test('el borrador se sincroniza con altas, bajas y cambios', () async {
      final id = await nuevoParte();
      final det = await env.partes.detalles(id);
      await env.partes.marcar(det[0].id, Situacion.permiso);

      await env.estudiantes.crear(nombre: 'Nuevo Alumno', grupoId: g2);
      await env.estudiantes.eliminar(det[1].estudianteId!);
      await env.estudiantes.actualizar(
        id: det[0].estudianteId!,
        nombre: 'Ana Uno Corregida',
        grupoId: g1,
        activo: true,
      );
      await env.partes.sincronizarBorrador(id);

      final nuevo = await env.partes.detalles(id);
      expect(nuevo.length, 7);
      final ana = nuevo.firstWhere(
        (d) => d.estudianteId == det[0].estudianteId,
      );
      expect(ana.nombreEstudiante, 'Ana Uno Corregida');
      expect(ana.situacion, Situacion.permiso);
      expect(nuevo.any((d) => d.nombreEstudiante == 'Nuevo Alumno'), isTrue);
      expect((await env.partes.obtener(id))!.totales.efectivo, 7);
    });

    test('limpieza elimina solo partes con más de 14 días', () async {
      now = DateTime(2026, 11, 1, 8);
      final viejo = await nuevoParte();
      await env.partes.marcarGenerado(viejo);
      now = DateTime(2026, 11, 20, 8);
      final reciente = await nuevoParte();
      await env.partes.marcarGenerado(reciente);
      now = DateTime(2026, 12, 3, 8);

      expect((await env.partes.historial()).map((p) => p.id), [reciente]);
      expect(await env.partes.limpiarAntiguos(), 1);
      expect(await env.partes.obtener(viejo), isNull);
      expect(await env.partes.detalles(viejo), isEmpty);
      expect(await env.partes.obtener(reciente), isNotNull);
      // Padrón, grupos, oficiales y configuración intactos.
      expect(await env.estudiantes.contarActivos(), 7);
      expect(await env.grupos.contar(), 2);
      expect(await env.oficiales.listar(), hasLength(1));
      expect(await env.config.nombreControlador(), 'Sgto. Ramos');
    });
  });

  group('importación Excel', () {
    final bytes = _buildXlsx(
      estudiantes: [
        ['NOMBRE', 'AÑO'],
        ['Yefri Antony Cuenca Mamani', 'Primer año'],
        ['Alex Rodriguez Godoy', 'Segundo año'],
        ['', ''],
        ['Ismael Rojas Agarapi', 'Cuarto año'],
        ['Sin Año', ''],
        ['yefri antony cuenca mamani', 'Primer año'],
      ],
      oficiales: [
        ['NOMBRE'],
        ['Cap. Juan Pérez'],
        ['Tte. Carlos Mendoza'],
      ],
    );

    test('lee, valida y detecta vacíos, errores y duplicados', () {
      final archivo = env.importador.leer(bytes);
      expect(archivo.estudiantes.map((e) => e.nombre), [
        'Yefri Antony Cuenca Mamani',
        'Alex Rodriguez Godoy',
        'Ismael Rojas Agarapi',
      ]);
      expect(archivo.oficiales.map((o) => o.nombre), [
        'Cap. Juan Pérez',
        'Tte. Carlos Mendoza',
      ]);
      expect(archivo.filasVacias, 1);
      expect(archivo.errores, hasLength(1));
      expect(archivo.duplicados, hasLength(1));
    });

    test('crea grupos automáticamente y guarda los datos', () async {
      await env.grupos.crear('Segundo año');
      final archivo = env.importador.leer(bytes);
      final plan = await env.importador.planificar(archivo);
      expect(plan.estudiantesNuevos, 3);
      expect(plan.gruposNuevos, ['Primer año', 'Cuarto año']);
      expect(plan.oficialesNuevos, 2);

      final r = await env.importador.aplicar(
        archivo,
        actualizarExistentes: false,
      );
      expect(r.estudiantesCreados, 3);
      expect(r.gruposCreados, 2);
      expect(r.oficialesCreados, 2);
      final grupos = await env.grupos.listar();
      expect(grupos.map((g) => g.nombre), [
        'Primer año',
        'Segundo año',
        'Cuarto año',
      ]);
      expect(grupos.map((g) => g.totalEstudiantes), [1, 1, 1]);
    });

    test('reimportar no duplica y permite conservar o actualizar', () async {
      final archivo = env.importador.leer(bytes);
      await env.importador.aplicar(archivo, actualizarExistentes: false);

      // Sin cambios: nada nuevo.
      var plan = await env.importador.planificar(archivo);
      expect(plan.estudiantesNuevos, 0);
      expect(plan.estudiantesSinCambios, 3);
      expect(plan.oficialesSinCambios, 2);

      // Alex pasa a Tercer año en el nuevo archivo.
      final bytes2 = _buildXlsx(
        estudiantes: [
          ['Nombre', 'Año'],
          ['Alex Rodriguez Godoy', 'Tercer año'],
        ],
        oficiales: [
          ['Nombre'],
          ['CAP. JUAN PÉREZ'],
        ],
      );
      final archivo2 = env.importador.leer(bytes2);
      plan = await env.importador.planificar(archivo2);
      expect(plan.estudiantesConflicto, hasLength(1));
      expect(plan.oficialesConflicto, hasLength(1));

      var r = await env.importador.aplicar(
        archivo2,
        actualizarExistentes: false,
      );
      expect(r.omitidos, 2);
      var grupos = await env.grupos.listar();
      expect(
        grupos.firstWhere((g) => g.nombre == 'Segundo año').totalEstudiantes,
        1,
      );

      r = await env.importador.aplicar(archivo2, actualizarExistentes: true);
      expect(r.estudiantesActualizados, 1);
      expect(r.oficialesActualizados, 1);
      grupos = await env.grupos.listar();
      expect(
        grupos.firstWhere((g) => g.nombre == 'Segundo año').totalEstudiantes,
        0,
      );
      expect(
        grupos.firstWhere((g) => g.nombre == 'Tercer año').totalEstudiantes,
        1,
      );
      expect(await env.estudiantes.contarActivos(), 3);
      expect(
        (await env.oficiales.listar()).map((o) => o.nombre),
        containsAll(['CAP. JUAN PÉREZ', 'Tte. Carlos Mendoza']),
      );
    });

    test('lee la plantilla incluida (creada con otra herramienta)', () async {
      final file = File('plantilla/plantilla_parte.xlsx');
      final archivo = env.importador.leer(await file.readAsBytes());
      expect(archivo.estudiantes, hasLength(3));
      expect(archivo.estudiantes.last.grupo, 'Cuarto año');
      expect(archivo.oficiales.map((o) => o.nombre), [
        'Cap. Juan Pérez',
        'Tte. Carlos Mendoza',
      ]);
      expect(archivo.errores, isEmpty);
    });

    test('rechaza archivos inválidos o sin columnas', () {
      expect(
        () => env.importador.leer([1, 2, 3, 4]),
        throwsA(isA<AppException>()),
      );
      final sinColumnas = _buildXlsx(
        estudiantes: [
          ['ALUMNO', 'CURSO X'],
          ['A', 'B'],
        ],
        oficiales: [
          ['NOMBRE'],
          ['Cap. A'],
        ],
      );
      expect(
        () => env.importador.leer(sinColumnas),
        throwsA(isA<AppException>()),
      );
    });

    test('la importación es transaccional', () async {
      final archivo = env.importador.leer(bytes);
      // Provoca un fallo a mitad de la importación con un trigger.
      await env.db.db.execute('''
        CREATE TRIGGER fallo BEFORE INSERT ON oficiales
        BEGIN SELECT RAISE(ABORT, 'fallo simulado'); END''');
      await expectLater(
        env.importador.aplicar(archivo, actualizarExistentes: false),
        throwsA(anything),
      );
      expect(await env.estudiantes.contarActivos(), 0);
      expect(await env.grupos.contar(), 0);
    });
  });
}
