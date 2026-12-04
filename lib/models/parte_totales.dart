/// Indicadores numéricos de un parte.
class ParteTotales {
  const ParteTotales({
    required this.efectivo,
    required this.faltan,
    required this.permisos,
    required this.guardias,
    required this.forman,
    required this.total,
  });

  static const zero = ParteTotales(
    efectivo: 0,
    faltan: 0,
    permisos: 0,
    guardias: 0,
    forman: 0,
    total: 0,
  );

  final int efectivo;
  final int faltan;
  final int permisos;
  final int guardias;
  final int forman;
  final int total;

  /// Cantidad de estudiantes con alguna novedad.
  int get novedades => faltan + permisos + guardias;

  factory ParteTotales.fromMap(Map<String, Object?> m) => ParteTotales(
    efectivo: m['efectivo'] as int,
    faltan: m['faltan'] as int,
    permisos: m['permisos'] as int,
    guardias: m['guardias'] as int,
    forman: m['forman'] as int,
    total: m['total'] as int,
  );

  /// Las columnas `asisten` y `no_forman` se conservan en la base por
  /// compatibilidad: asisten = forman y no_forman = 0.
  Map<String, Object?> toMap() => {
    'efectivo': efectivo,
    'faltan': faltan,
    'permisos': permisos,
    'guardias': guardias,
    'asisten': forman,
    'no_forman': 0,
    'forman': forman,
    'total': total,
  };

  @override
  bool operator ==(Object other) =>
      other is ParteTotales &&
      other.efectivo == efectivo &&
      other.faltan == faltan &&
      other.permisos == permisos &&
      other.guardias == guardias &&
      other.forman == forman &&
      other.total == total;

  @override
  int get hashCode =>
      Object.hash(efectivo, faltan, permisos, guardias, forman, total);

  @override
  String toString() =>
      'ParteTotales(efectivo: $efectivo, faltan: $faltan, permisos: $permisos, '
      'guardias: $guardias, forman: $forman, total: $total)';
}
