import 'dart:convert';

import 'package:archive/archive.dart';

/// Corrige variantes válidas de .xlsx que el paquete `excel` no entiende.
///
/// Algunas herramientas (openpyxl, exportadores web) enlazan las hojas con
/// rutas absolutas (`Target="/xl/worksheets/sheet1.xml"`). El estándar lo
/// permite, pero `excel` solo resuelve rutas relativas a `xl/`.
abstract final class XlsxNormalizer {
  static const _rels = 'xl/_rels/workbook.xml.rels';
  static final _absolute = RegExp(r'Target="/xl/');

  static List<int> normalize(List<int> bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return bytes; // No es un zip: `excel` informará el error.
    }
    final rels = archive.findFile(_rels);
    if (rels == null) return bytes;
    final xml = utf8.decode(rels.content as List<int>, allowMalformed: true);
    if (!_absolute.hasMatch(xml)) return bytes;

    final fixed = utf8.encode(xml.replaceAll(_absolute, 'Target="'));
    final out = Archive();
    for (final file in archive.files) {
      if (file.name == _rels) {
        out.addFile(ArchiveFile(_rels, fixed.length, fixed));
      } else if (file.isFile) {
        final content = file.content as List<int>;
        out.addFile(ArchiveFile(file.name, content.length, content));
      }
    }
    return ZipEncoder().encode(out) ?? bytes;
  }
}
