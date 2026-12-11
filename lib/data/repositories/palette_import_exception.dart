/// An imported palette file was refused. [errors] are short English
/// texts for the UI (from `PaletteValidator` or the file itself).
class PaletteImportException implements Exception {
  const PaletteImportException(this.errors);

  final List<String> errors;

  @override
  String toString() => 'PaletteImportException($errors)';
}
