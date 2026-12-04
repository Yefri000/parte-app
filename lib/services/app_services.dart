import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../repositories/config_repository.dart';
import '../repositories/data_bus.dart';
import '../repositories/estudiante_repository.dart';
import '../repositories/grupo_repository.dart';
import '../repositories/oficial_repository.dart';
import '../repositories/parte_repository.dart';
import 'excel_import_service.dart';
import 'settings_service.dart';

/// Contenedor de los servicios de la aplicación.
class AppServices {
  AppServices({required this.database, required this.settings})
    : bus = DataBus() {
    final db = database.db;
    config = ConfigRepository(db, bus);
    grupos = GrupoRepository(db, bus);
    estudiantes = EstudianteRepository(db, bus);
    oficiales = OficialRepository(db, bus);
    partes = ParteRepository(db, bus);
    importador = ExcelImportService(db, bus);
  }

  final AppDatabase database;
  final SettingsService settings;
  final DataBus bus;
  late final ConfigRepository config;
  late final GrupoRepository grupos;
  late final EstudianteRepository estudiantes;
  late final OficialRepository oficiales;
  late final ParteRepository partes;
  late final ExcelImportService importador;

  /// Pestaña activa de la navegación inferior.
  final tab = ValueNotifier<int>(0);

  static Future<AppServices> create() async {
    final database = await AppDatabase.open();
    final settings = await SettingsService.load();
    return AppServices(database: database, settings: settings);
  }

  /// Elimina los partes con más de 14 días.
  Future<void> limpiarHistorial() async {
    try {
      await partes.limpiarAntiguos();
      await settings.registrarLimpieza(DateTime.now());
    } catch (e, s) {
      debugPrint('Error al limpiar historial: $e\n$s');
    }
  }
}
