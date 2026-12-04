import 'package:excel/excel.dart';

import '../utils/app_exception.dart';
import '../utils/text_utils.dart';
import 'xlsx_normalizer.dart';

class FilaEstudiante {
  const FilaEstudiante(this.fila, this.nombre, this.grupo);
  final int fila;
  final String nombre;
  final String grupo;
}

class FilaOficial {
  const FilaOficial(this.fila, this.nombre);
  final int fila;
  final String nombre;
}

/// Contenido leído y validado de un archivo .xlsx.
class ArchivoImportacion {
  ArchivoImportacion({
    required this.estudiantes,
    required this.oficiales,
    required this.filasVacias,
    required this.duplicados,
    required this.errores,
    required this.advertencias,
  });

  final List<FilaEstudiante> estudiantes;
  final List<FilaOficial> oficiales;
  final int filasVacias;

  /// Registros repetidos dentro del mismo archivo (se ignoran).
  final List<String> duplicados;

  /// Filas incompletas que no se importarán.
  final List<String> errores;
  final List<String> advertencias;
}

/// Lee la hoja ESTUDIANTES (NOMBRE, AÑO) y la hoja OFICIALES (NOMBRE).
abstract final class ExcelParser {
  static const _nombreHeaders = {'nombre', 'nombres', 'nombre completo'};
  static const _anioHeaders = {'ano', 'anio', 'grupo', 'curso'};

  static ArchivoImportacion parse(List<int> bytes) {
    final Excel excel;
    try {
      excel = Excel.decodeBytes(XlsxNormalizer.normalize(bytes));
    } catch (_) {
      throw const AppException(
        'No se pudo leer el archivo. Verifique que sea un documento .xlsx válido.',
      );
    }

    final advertencias = <String>[];
    final errores = <String>[];
    final duplicados = <String>[];
    var filasVacias = 0;

    final names = excel.tables.keys.toList();
    var hojaEst = _findSheet(names, 'estudiante');
    var hojaOfi = _findSheet(names, 'oficial');
    if (hojaEst == null && hojaOfi == null && names.length >= 2) {
      hojaEst = names[0];
      hojaOfi = names[1];
      advertencias.add(
        'No se encontraron hojas llamadas ESTUDIANTES y OFICIALES; se usaron "${names[0]}" y "${names[1]}".',
      );
    }
    if (hojaEst == null && hojaOfi == null) {
      throw const AppException(
        'El archivo debe contener las hojas ESTUDIANTES y OFICIALES.',
      );
    }

    // ---------------------------------------------------------- ESTUDIANTES
    final estudiantes = <FilaEstudiante>[];
    if (hojaEst == null) {
      advertencias.add('No se encontró la hoja ESTUDIANTES.');
    } else {
      final rows = _rows(excel.tables[hojaEst]!);
      final header = _findHeader(
        rows,
        required: [_nombreHeaders, _anioHeaders],
      );
      if (header == null) {
        throw AppException(
          'La hoja "$hojaEst" debe tener las columnas NOMBRE y AÑO.',
        );
      }
      final (headerRow, cols) = header;
      final seen = <String>{};
      final last = _lastNonEmpty(rows);
      for (var i = headerRow + 1; i <= last; i++) {
        final nombre = cleanName(_cell(rows[i], cols[0]));
        final grupo = cleanName(_cell(rows[i], cols[1]));
        final fila = i + 1;
        if (nombre.isEmpty && grupo.isEmpty) {
          filasVacias++;
        } else if (nombre.isEmpty) {
          errores.add('ESTUDIANTES fila $fila: falta el NOMBRE.');
        } else if (grupo.isEmpty) {
          errores.add('ESTUDIANTES fila $fila: falta el AÑO de "$nombre".');
        } else if (!seen.add(normalizeKey(nombre))) {
          duplicados.add('ESTUDIANTES fila $fila: "$nombre" está repetido.');
        } else {
          estudiantes.add(FilaEstudiante(fila, nombre, grupo));
        }
      }
    }

    // ---------------------------------------------------------- OFICIALES
    final oficiales = <FilaOficial>[];
    if (hojaOfi == null) {
      advertencias.add('No se encontró la hoja OFICIALES.');
    } else {
      final rows = _rows(excel.tables[hojaOfi]!);
      final header = _findHeader(rows, required: [_nombreHeaders]);
      if (header == null) {
        throw AppException('La hoja "$hojaOfi" debe tener la columna NOMBRE.');
      }
      final (headerRow, cols) = header;
      final seen = <String>{};
      final last = _lastNonEmpty(rows);
      for (var i = headerRow + 1; i <= last; i++) {
        final nombre = cleanName(_cell(rows[i], cols[0]));
        final fila = i + 1;
        if (nombre.isEmpty) {
          filasVacias++;
        } else if (!seen.add(normalizeKey(nombre))) {
          duplicados.add('OFICIALES fila $fila: "$nombre" está repetido.');
        } else {
          oficiales.add(FilaOficial(fila, nombre));
        }
      }
    }

    if (estudiantes.isEmpty && oficiales.isEmpty) {
      throw const AppException(
        'El archivo no contiene registros para importar.',
      );
    }

    return ArchivoImportacion(
      estudiantes: estudiantes,
      oficiales: oficiales,
      filasVacias: filasVacias,
      duplicados: duplicados,
      errores: errores,
      advertencias: advertencias,
    );
  }

  static String? _findSheet(List<String> names, String key) {
    for (final n in names) {
      if (normalizeKey(n).startsWith(key)) return n;
    }
    for (final n in names) {
      if (normalizeKey(n).contains(key)) return n;
    }
    return null;
  }

  static List<List<String>> _rows(Sheet sheet) => [
    for (final row in sheet.rows)
      [for (final cell in row) cell?.value == null ? '' : _text(cell!.value!)],
  ];

  static String _text(CellValue value) => switch (value) {
    DoubleCellValue(:final value) when value == value.truncateToDouble() =>
      value.toInt().toString(),
    _ => value.toString(),
  };

  static String _cell(List<String> row, int col) =>
      col < row.length ? row[col] : '';

  static int _lastNonEmpty(List<List<String>> rows) {
    for (var i = rows.length - 1; i >= 0; i--) {
      if (rows[i].any((c) => c.trim().isNotEmpty)) return i;
    }
    return -1;
  }

  /// Busca la fila de encabezados en las primeras filas de la hoja.
  /// Devuelve el índice de la fila y el índice de cada columna requerida.
  static (int, List<int>)? _findHeader(
    List<List<String>> rows, {
    required List<Set<String>> required,
  }) {
    final limit = rows.length < 15 ? rows.length : 15;
    for (var r = 0; r < limit; r++) {
      final keys = rows[r].map(normalizeKey).toList();
      final cols = <int>[];
      for (final options in required) {
        final idx = keys.indexWhere(options.contains);
        if (idx < 0) break;
        cols.add(idx);
      }
      if (cols.length == required.length) return (r, cols);
    }
    return null;
  }
}
