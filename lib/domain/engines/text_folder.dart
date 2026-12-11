/// Text for searching: lower-case and without accents, so "sia" finds
/// "Sía" and "espanol" finds "español". Pure Dart, no I/O.
abstract final class TextFolder {
  static const _accents = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'å': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ø': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ñ': 'n',
    'ç': 'c',
    'ý': 'y',
    'ÿ': 'y',
  };

  /// [text] in lower case, without accents.
  static String fold(String text) {
    final buffer = StringBuffer();
    for (final char in text.toLowerCase().split('')) {
      buffer.write(_accents[char] ?? char);
    }
    return buffer.toString();
  }

  /// Whether [text] contains [query], ignoring case, accents and the
  /// spaces around [query]. An empty query matches everything.
  static bool contains(String text, String query) {
    final needle = fold(query.trim());
    return needle.isEmpty || fold(text).contains(needle);
  }
}
