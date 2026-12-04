import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias sencillas guardadas con SharedPreferences.
class SettingsService {
  SettingsService(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboarding = 'onboarding_completado';
  static const _kUltimaLimpieza = 'ultima_limpieza_ms';

  static Future<SettingsService> load() async =>
      SettingsService(await SharedPreferences.getInstance());

  bool get onboardingCompletado => _prefs.getBool(_kOnboarding) ?? false;
  Future<void> completarOnboarding() => _prefs.setBool(_kOnboarding, true);

  DateTime? get ultimaLimpieza {
    final ms = _prefs.getInt(_kUltimaLimpieza);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> registrarLimpieza(DateTime when) =>
      _prefs.setInt(_kUltimaLimpieza, when.millisecondsSinceEpoch);
}
