import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Comparte contenido mediante el menú nativo de Android.
abstract final class ShareService {
  /// Captura el widget bajo [boundaryKey] (un [RepaintBoundary]) como PNG y
  /// lo comparte como imagen.
  static Future<void> compartirImagen(
    GlobalKey boundaryKey, {
    required String nombreArchivo,
  }) async {
    final boundary =
        boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) throw StateError('No hay nada que capturar.');
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) throw StateError('No se pudo generar la imagen.');
    final file = await _tempFile(nombreArchivo, data.buffer.asUint8List());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        subject: 'PARTE!!',
      ),
    );
  }

  /// Comparte un archivo ya generado (por ejemplo, un Excel).
  static Future<void> compartirArchivo(
    Uint8List bytes,
    String nombreArchivo,
    String mimeType,
  ) async {
    final file = await _tempFile(nombreArchivo, bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        subject: nombreArchivo,
      ),
    );
  }

  static Future<File> _tempFile(String name, Uint8List bytes) async {
    final dir = Directory(
      p.join((await getTemporaryDirectory()).path, 'compartir'),
    );
    await dir.create(recursive: true);
    // Limpia archivos compartidos anteriormente para no acumular espacio.
    for (final old in dir.listSync()) {
      try {
        old.deleteSync();
      } catch (_) {}
    }
    final file = File(p.join(dir.path, name));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
