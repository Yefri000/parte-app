import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../models/parte.dart';
import '../models/situacion.dart';
import '../utils/date_utils.dart';
import '../utils/year_label.dart';

/// Un parte del historial con su detalle.
typedef ParteConDetalle = ({Parte parte, List<DetalleParte> detalles});

/// Genera el historial de partes como documento Excel (.xlsx) con dos hojas:
/// PARTES (un renglón por parte) y NOVEDADES (faltas, permisos y guardias).
abstract final class HistoryExportService {
  static const mimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  static String nombreArchivo(DateTime now) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'historial_partes_${now.year}-${two(now.month)}-${two(now.day)}.xlsx';
  }

  static Uint8List generar(List<ParteConDetalle> partes) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();

    final header = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#FF0A2557'),
    );

    final hojaPartes = excel['PARTES'];
    _row(hojaPartes, [
      'N.º',
      'Fecha de creación',
      'Última edición',
      'Estado',
      'Capitán de servicio',
      'Controlador',
      'Efectivo',
      'Faltan',
      'Permisos',
      'Guardias',
      'Forman',
      'Total',
    ], style: header);
    for (final (:parte, detalles: _) in partes) {
      final t = parte.totales;
      _row(hojaPartes, [
        parte.id,
        formatNumericDateTime(parte.fechaCreacion),
        formatNumericDateTime(parte.fechaModificacion),
        parte.estado.label,
        parte.nombreOficial,
        parte.nombreControlador,
        t.efectivo,
        t.faltan,
        t.permisos,
        t.guardias,
        t.forman,
        t.total,
      ]);
    }
    const anchosPartes = [6.0, 18.0, 18.0, 11.0, 30.0, 26.0];
    for (var i = 0; i < anchosPartes.length; i++) {
      hojaPartes.setColumnWidth(i, anchosPartes[i]);
    }

    final hojaNovedades = excel['NOVEDADES'];
    _row(hojaNovedades, [
      'N.º parte',
      'Fecha del parte',
      'Capitán de servicio',
      'Situación',
      'Año',
      'Estudiante',
    ], style: header);
    const orden = [Situacion.falta, Situacion.permiso, Situacion.guardia];
    for (final (:parte, :detalles) in partes) {
      for (final situacion in orden) {
        final items = detalles.where((d) => d.situacion == situacion).toList()
          ..sort((a, b) {
            final c = a.ordenGrupo.compareTo(b.ordenGrupo);
            return c != 0
                ? c
                : a.nombreEstudiante.compareTo(b.nombreEstudiante);
          });
        for (final d in items) {
          _row(hojaNovedades, [
            parte.id,
            formatNumericDateTime(parte.fechaCreacion),
            parte.nombreOficial,
            situacion.label,
            shortYearLabel(d.nombreGrupo),
            d.nombreEstudiante,
          ]);
        }
      }
    }
    const anchosNovedades = [10.0, 18.0, 30.0, 12.0, 14.0, 40.0];
    for (var i = 0; i < anchosNovedades.length; i++) {
      hojaNovedades.setColumnWidth(i, anchosNovedades[i]);
    }

    if (defaultSheet != null) excel.delete(defaultSheet);
    excel.setDefaultSheet('PARTES');
    return Uint8List.fromList(excel.encode()!);
  }

  static void _row(Sheet sheet, List<Object> values, {CellStyle? style}) {
    final row = sheet.maxRows;
    for (var col = 0; col < values.length; col++) {
      final v = values[col];
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
      );
      cell.value = v is int ? IntCellValue(v) : TextCellValue('$v');
      if (style != null) cell.cellStyle = style;
    }
  }
}
