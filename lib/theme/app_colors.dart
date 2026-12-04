import 'package:material_ui/material_ui.dart';

/// Paleta "Military Minimal — Azul y Oro EMI".
/// Azul y amarillo tomados del escudo de la institución.
abstract final class AppColors {
  /// Azul institucional del escudo.
  static const blue = Color(0xFF004DA5);

  /// Azul marino profundo para cabeceras y botones principales.
  static const navy = Color(0xFF0A2557);

  /// Amarillo del escudo, para usar sobre fondos azules.
  static const yellow = Color(0xFFFAED01);

  /// Dorado oscuro, legible sobre fondos claros (iconos y acentos).
  static const gold = Color(0xFFC29A00);

  /// Amarillo muy suave para selecciones y realces.
  static const goldSoft = Color(0xFFFFF5C4);

  static const background = Color(0xFFF2F4F8);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF111B33);
  static const textSecondary = Color(0xFF5C667B);

  static const falta = Color(0xFFC0392B);
  static const permiso = Color(0xFFD97706);
  static const guardia = Color(0xFF3F6E9C);

  /// Borde suave usado en tarjetas y divisores.
  static const border = Color(0xFFD8DEEA);
}
