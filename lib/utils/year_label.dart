import 'text_utils.dart';

const _ordinalWords = {
  'primer': 1,
  'primero': 1,
  'segundo': 2,
  'tercer': 3,
  'tercero': 3,
  'cuarto': 4,
  'quinto': 5,
  'sexto': 6,
  'septimo': 7,
  'setimo': 7,
  'octavo': 8,
  'noveno': 9,
  'decimo': 10,
};

const _suffixes = {
  1: 'er',
  2: 'do',
  3: 'er',
  4: 'to',
  5: 'to',
  6: 'to',
  7: 'mo',
  8: 'vo',
  9: 'no',
  10: 'mo',
};

final _numeric = RegExp(
  r'^(\d{1,2})\s*(?:er|ro|do|to|mo|no|vo|°|º|\.)?\s*(?:ano)?$',
);

/// Detecta el número de año a partir del nombre del grupo.
/// "Primer año" → 1, "2do año" → 2, "Tercero" → 3. Si no se reconoce → null.
int? yearNumberOf(String groupName) {
  final key = normalizeKey(groupName);
  final numeric = _numeric.firstMatch(key);
  if (numeric != null) return int.tryParse(numeric.group(1)!);
  final words = key.split(' ');
  if (words.isEmpty) return null;
  final first = _ordinalWords[words.first];
  if (first == null) return null;
  if (words.length == 1 || (words.length == 2 && words[1] == 'ano')) {
    return first;
  }
  return null;
}

/// Etiqueta abreviada usada en el texto compartido: "1er año", "2do año"...
/// Si el nombre no corresponde a un año reconocible, se devuelve tal cual.
String shortYearLabel(String groupName) {
  final n = yearNumberOf(groupName);
  if (n == null) return cleanName(groupName);
  final suffix = _suffixes[n] ?? '°';
  return '$n$suffix año';
}
