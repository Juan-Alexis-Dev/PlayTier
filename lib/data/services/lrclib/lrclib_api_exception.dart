/// Non-success response from the LRCLIB API (other than 404 "not found").
class LrcLibApiException implements Exception {
  const LrcLibApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'LrcLibApiException($statusCode, $message)';
}
