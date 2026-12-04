import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:parte/models/parte.dart';
import 'package:parte/models/situacion.dart';
import 'package:parte/services/history_export_service.dart';
import 'package:parte/services/parte_calculator.dart';

DetalleParte _d(int id, String nombre, String grupo, int orden, Situacion s) =>
    DetalleParte(
      id: id,
      parteId: 7,
      estudianteId: id,
      nombreEstudiante: nombre,
      nombreGrupo: grupo,
      ordenGrupo: orden,
      situacion: s,
    );

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  test('el historial se exporta a Excel con partes y novedades', () {
    final detalles = [
      _d(1, 'Guardia Uno', 'Primer año', 0, Situacion.guardia),
      _d(2, 'Falta Dos', 'Segundo año', 1, Situacion.falta),
      _d(3, 'Permiso Tres', 'Primer año', 0, Situacion.permiso),
      _d(4, 'Forma Cuatro', 'Primer año', 0, Situacion.forma),
    ];
    final parte = Parte(
      id: 7,
      fechaCreacion: DateTime(2026, 12, 3, 7, 30),
      fechaModificacion: DateTime(2026, 12, 3, 9, 15),
      estado: EstadoParte.generado,
      oficialId: 1,
      nombreOficial: 'Cap. Juan Pérez',
      nombreControlador: 'Sgto. Ramos',
      totales: ParteCalculator.fromSituaciones(
        detalles.map((d) => d.situacion),
      ),
    );
    expect(parte.fueEditado, isTrue);

    final bytes = HistoryExportService.generar([
      (parte: parte, detalles: detalles),
    ]);
    final excel = Excel.decodeBytes(bytes);
    expect(excel.tables.keys, containsAll(['PARTES', 'NOVEDADES']));

    String cell(Sheet s, int row, int col) =>
        s.rows[row][col]?.value.toString() ?? '';

    final partes = excel.tables['PARTES']!;
    expect(partes.maxRows, 2);
    expect(cell(partes, 0, 1), 'Fecha de creación');
    expect(cell(partes, 1, 1), '03/12/2026 07:30');
    expect(cell(partes, 1, 2), '03/12/2026 09:15');
    expect(cell(partes, 1, 4), 'Cap. Juan Pérez');
    expect(cell(partes, 1, 6), '4'); // efectivo
    expect(cell(partes, 1, 10), '1'); // forman

    final novedades = excel.tables['NOVEDADES']!;
    expect(novedades.maxRows, 4); // encabezado + 3 novedades
    // Orden: faltas, permisos y guardias al final.
    expect(cell(novedades, 1, 3), 'Falta');
    expect(cell(novedades, 2, 3), 'Permiso');
    expect(cell(novedades, 3, 3), 'Guardia');
    expect(cell(novedades, 3, 4), '1er año');
    expect(cell(novedades, 3, 5), 'Guardia Uno');
  });
}
