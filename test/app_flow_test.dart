import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:parte/app.dart';
import 'package:parte/database/app_database.dart';
import 'package:parte/models/situacion.dart';
import 'package:parte/services/app_services.dart';
import 'package:parte/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Deja avanzar las operaciones reales de SQLite y redibuja.
Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await settle(tester);
}

void main() {
  sqfliteFfiInit();

  testWidgets(
    'flujo completo: inicio, parte, marcación, vista previa e historial',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      await initializeDateFormatting('es');
      late AppServices s;
      await tester.runAsync(() async {
        final db = await AppDatabase.open(
          factory: databaseFactoryFfiNoIsolate,
          path: inMemoryDatabasePath,
        );
        s = AppServices(database: db, settings: await SettingsService.load());
      });

      await tester.pumpWidget(ParteApp(services: s));
      await settle(tester);

      // 1. Primer inicio.
      expect(find.text('PARTE!!'), findsOneWidget);
      expect(find.text('CONTROL DE EFECTIVOS'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Sgto. Ramos');
      await tapText(tester, 'COMENZAR');
      expect(find.text('Sgto. Ramos'), findsOneWidget);
      expect(find.text('NUEVO PARTE'), findsOneWidget);

      // Padrón mínimo creado con los repositorios reales.
      await tester.runAsync(() async {
        final g1 = await s.grupos.crear('Primer año');
        final g2 = await s.grupos.crear('Segundo año');
        await s.estudiantes.crear(
          nombre: 'Yefri Antony Cuenca Mamani',
          grupoId: g1,
        );
        await s.estudiantes.crear(
          nombre: 'Jose Amapo Armando Rivera',
          grupoId: g1,
        );
        await s.estudiantes.crear(nombre: 'Alex Rodriguez Godoy', grupoId: g2);
        await s.oficiales.crear('Cap. Juan Pérez');
      });
      await settle(tester);
      expect(find.text('3'), findsWidgets); // residentes

      // 2. Nuevo parte: seleccionar capitán.
      await tapText(tester, 'NUEVO PARTE');
      expect(find.text('Seleccione al capitán de servicio'), findsOneWidget);
      await tapText(tester, 'Cap. Juan Pérez');
      await tapText(tester, 'CONTINUAR');
      expect(find.text('Parte en curso'), findsOneWidget);

      // 3. Marcar en Primer año, buscar y cambiar de grupo.
      await tapText(tester, 'Primer año');
      await tester.enterText(find.byType(TextField), 'yefri cuenca');
      await settle(tester);
      expect(find.text('Jose Amapo Armando Rivera'), findsNothing);
      await tapText(tester, 'Falta');
      await tester.enterText(find.byType(TextField), '');
      await settle(tester);
      expect(find.text('FALTA'), findsOneWidget);

      await tapText(tester, 'Segundo año'); // botón "siguiente grupo"
      await tapText(tester, 'Guardia');
      await tapText(tester, 'Guardia'); // desmarca
      await tapText(tester, 'Permiso');

      final borrador = (await tester.runAsync(
        () => s.partes.borradorActual(),
      ))!;
      expect(borrador.totales.faltan, 1);
      expect(borrador.totales.permisos, 1);
      expect(borrador.totales.guardias, 0);
      expect(borrador.totales.forman, 1);

      // Las marcaciones se conservan al volver al primer grupo.
      await tapText(tester, 'Primer año');
      expect(find.text('FALTA'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await settle(tester);

      // 4. Generar parte y vista previa.
      await tapText(tester, 'GENERAR PARTE');
      expect(find.text('Vista previa'), findsOneWidget);
      expect(find.text('Est. Yefri Antony Cuenca Mamani'), findsOneWidget);
      expect(find.text('Est. Alex Rodriguez Godoy'), findsOneWidget);
      expect(find.text('-1er año-'), findsOneWidget);

      // 5. Editar desde la vista previa y regenerar.
      await tapText(tester, 'EDITAR PARTE');
      await tapText(tester, 'Primer año');
      await tapText(tester, 'Guardia');
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await settle(tester);
      await tapText(tester, 'GENERAR PARTE');
      final detalles = await tester.runAsync(
        () => s.partes.detalles(borrador.id),
      );
      expect(
        detalles!.where((d) => d.situacion == Situacion.guardia),
        hasLength(1),
      );

      // 6. Guardar y salir.
      await tapText(tester, 'GUARDAR Y SALIR');
      expect(find.text('NUEVO PARTE'), findsOneWidget);
      final guardado = await tester.runAsync(
        () => s.partes.obtener(borrador.id),
      );
      expect(guardado!.esBorrador, isFalse);

      // 7. Historial.
      await tapText(tester, 'Historial');
      expect(find.text('Cap. Juan Pérez'), findsOneWidget);
      expect(find.text('GENERADO'), findsOneWidget);
      expect(find.textContaining('Guardado:'), findsOneWidget);
      expect(find.text('DESCARGAR EXCEL'), findsOneWidget);
      await tapText(tester, 'Cap. Juan Pérez');
      expect(find.text('Vista previa'), findsOneWidget);
      expect(find.text('COMPARTIR'), findsOneWidget);

      await tester.runAsync(() => s.database.close());
    },
  );
}
