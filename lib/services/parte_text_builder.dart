import '../models/parte.dart';
import '../models/parte_totales.dart';
import '../models/situacion.dart';
import '../utils/year_label.dart';

/// Sección de nombres agrupados por año dentro del parte.
class SeccionParte {
  const SeccionParte(this.titulo, this.situacion, this.grupos);
  final String titulo;
  final Situacion situacion;

  /// Lista ordenada de (etiqueta del año, nombres).
  final List<MapEntry<String, List<String>>> grupos;

  bool get isEmpty => grupos.isEmpty;
}

/// Genera el texto del parte para compartir.
abstract final class ParteTextBuilder {
  /// Orden de las secciones: las guardias siempre al final.
  static const _secciones = [
    (Situacion.falta, 'FALTAS'),
    (Situacion.permiso, 'PERMISOS'),
    (Situacion.guardia, 'GUARDIAS'),
  ];

  static List<SeccionParte> secciones(List<DetalleParte> detalles) {
    final result = <SeccionParte>[];
    for (final (situacion, titulo) in _secciones) {
      final items = detalles.where((d) => d.situacion == situacion).toList()
        ..sort((a, b) {
          final byOrder = a.ordenGrupo.compareTo(b.ordenGrupo);
          if (byOrder != 0) return byOrder;
          final byGroup = a.nombreGrupo.compareTo(b.nombreGrupo);
          if (byGroup != 0) return byGroup;
          return a.nombreEstudiante.compareTo(b.nombreEstudiante);
        });
      final grupos = <MapEntry<String, List<String>>>[];
      String? currentKey;
      for (final d in items) {
        final key = '${d.ordenGrupo}|${d.nombreGrupo}';
        if (key != currentKey) {
          grupos.add(MapEntry(shortYearLabel(d.nombreGrupo), []));
          currentKey = key;
        }
        grupos.last.value.add(d.nombreEstudiante);
      }
      if (grupos.isNotEmpty) {
        result.add(SeccionParte(titulo, situacion, grupos));
      }
    }
    return result;
  }

  static String build({
    required String nombreOficial,
    required ParteTotales totales,
    required List<DetalleParte> detalles,
  }) {
    final b = StringBuffer()
      ..writeln('PARTE!!')
      ..writeln()
      ..writeln('CAP DE SERVICIO: $nombreOficial')
      ..writeln()
      ..writeln('Efectivo: ${totales.efectivo}')
      ..writeln()
      ..writeln('Faltan: ${totales.faltan}')
      ..writeln()
      ..writeln('Permisos: ${totales.permisos}')
      ..writeln()
      ..writeln('Guardias: ${totales.guardias}')
      ..writeln()
      ..writeln('Forman: ${totales.forman}')
      ..writeln()
      ..write('Total: ${totales.total}');

    for (final seccion in secciones(detalles)) {
      b
        ..writeln()
        ..writeln()
        ..writeln()
        ..write(seccion.titulo);
      for (final grupo in seccion.grupos) {
        b
          ..writeln()
          ..writeln()
          ..writeln('-${grupo.key}-')
          ..writeln();
        b.write(grupo.value.map((n) => 'Est. $n').join('\n'));
      }
    }
    return b.toString();
  }
}
