/// Utilidades de texto para nombres y búsquedas.
library;

const _accents = {
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'â': 'a',
  'ã': 'a',
  'é': 'e',
  'è': 'e',
  'ë': 'e',
  'ê': 'e',
  'í': 'i',
  'ì': 'i',
  'ï': 'i',
  'î': 'i',
  'ó': 'o',
  'ò': 'o',
  'ö': 'o',
  'ô': 'o',
  'õ': 'o',
  'ú': 'u',
  'ù': 'u',
  'ü': 'u',
  'û': 'u',
  'ñ': 'n',
  'ç': 'c',
};

final _spaces = RegExp(r'\s+');

/// Limpia un nombre para mostrarlo/guardarlo: sin espacios repetidos.
String cleanName(String value) => value.trim().replaceAll(_spaces, ' ');

/// Clave normalizada para comparar nombres (sin mayúsculas ni tildes).
String normalizeKey(String value) {
  final lower = cleanName(value).toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_accents[ch] ?? ch);
  }
  return buffer.toString();
}

/// Devuelve true si [name] contiene todos los fragmentos de [query].
bool matchesQuery(String name, String query) {
  final q = normalizeKey(query);
  if (q.isEmpty) return true;
  final target = normalizeKey(name);
  return q.split(' ').every(target.contains);
}
