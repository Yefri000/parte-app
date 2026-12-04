import 'package:intl/intl.dart';

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Jueves, 3 de diciembre de 2026"
String formatLongDate(DateTime d) =>
    _capitalize(DateFormat("EEEE, d 'de' MMMM 'de' y", 'es').format(d));

/// "Jue 3 dic · 07:45"
String formatShortDateTime(DateTime d) =>
    _capitalize(DateFormat("EEE d MMM · HH:mm", 'es').format(d))
        .replaceAll('.', '');

/// "03/12/2026 07:45"
String formatNumericDateTime(DateTime d) =>
    DateFormat('dd/MM/yyyy HH:mm', 'es').format(d);

String greetingFor(DateTime d) {
  if (d.hour < 12) return 'Buenos días';
  if (d.hour < 19) return 'Buenas tardes';
  return 'Buenas noches';
}
