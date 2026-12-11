/// The levels file refused by `LevelsBackupCodec`, with every error.
class LevelsFileException implements Exception {
  const LevelsFileException(this.errors);

  final List<String> errors;

  @override
  String toString() => 'LevelsFileException($errors)';
}
