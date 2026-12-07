/// A key that was refused before saving it, with the text for the user.
class ApiKeyException implements Exception {
  const ApiKeyException(this.message);

  final String message;

  @override
  String toString() => 'ApiKeyException($message)';
}
