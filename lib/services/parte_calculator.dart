import '../models/parte_totales.dart';
import '../models/situacion.dart';

/// Lógica de negocio de los indicadores del parte.
///
/// EFECTIVO = FALTAN + PERMISOS + GUARDIAS + FORMAN
/// TOTAL    = EFECTIVO
abstract final class ParteCalculator {
  /// Calcula los indicadores a partir de la situación de cada estudiante.
  static ParteTotales fromSituaciones(Iterable<Situacion> situaciones) {
    var efectivo = 0, faltan = 0, permisos = 0, guardias = 0;
    for (final s in situaciones) {
      efectivo++;
      switch (s) {
        case Situacion.falta:
          faltan++;
        case Situacion.permiso:
          permisos++;
        case Situacion.guardia:
          guardias++;
        case Situacion.forma:
          break;
      }
    }
    return fromCounts(
      efectivo: efectivo,
      faltan: faltan,
      permisos: permisos,
      guardias: guardias,
    );
  }

  /// Calcula los indicadores a partir de conteos. Lanza [ArgumentError]
  /// si los conteos son negativos o superan el efectivo.
  static ParteTotales fromCounts({
    required int efectivo,
    required int faltan,
    required int permisos,
    required int guardias,
  }) {
    if ([efectivo, faltan, permisos, guardias].any((v) => v < 0)) {
      throw ArgumentError('Los conteos no pueden ser negativos.');
    }
    final forman = efectivo - faltan - permisos - guardias;
    if (forman < 0) {
      throw ArgumentError(
        'Faltas, permisos y guardias superan el efectivo ($efectivo).',
      );
    }
    final totales = ParteTotales(
      efectivo: efectivo,
      faltan: faltan,
      permisos: permisos,
      guardias: guardias,
      forman: forman,
      total: efectivo,
    );
    assert(isConsistent(totales));
    return totales;
  }

  /// Verifica las igualdades matemáticas del parte.
  static bool isConsistent(ParteTotales t) {
    final values = [
      t.efectivo,
      t.faltan,
      t.permisos,
      t.guardias,
      t.forman,
      t.total,
    ];
    if (values.any((v) => v < 0)) return false;
    return t.efectivo == t.faltan + t.permisos + t.guardias + t.forman &&
        t.total == t.efectivo;
  }
}
