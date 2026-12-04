/// Situación de un estudiante dentro de un parte.
/// [forma] es la situación por defecto (sin novedad).
enum Situacion {
  forma('FORMA', 'Forma'),
  falta('FALTA', 'Falta'),
  permiso('PERMISO', 'Permiso'),
  guardia('GUARDIA', 'Guardia');

  const Situacion(this.dbValue, this.label);

  final String dbValue;
  final String label;

  bool get isSpecial => this != Situacion.forma;

  /// Situaciones que se pueden marcar, en el orden de los botones.
  /// Las guardias siempre van al final.
  static const marcables = [falta, permiso, guardia];

  static Situacion fromDb(String value) {
    // Versiones anteriores tenían "No forma"; hoy equivale a falta.
    if (value == 'NO_FORMA') return Situacion.falta;
    return Situacion.values.firstWhere(
      (s) => s.dbValue == value,
      orElse: () => throw ArgumentError('Situación desconocida: $value'),
    );
  }
}
