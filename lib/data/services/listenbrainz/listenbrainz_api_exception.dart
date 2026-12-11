/// Error answer from ListenBrainz (HTTP status not 2xx).
class ListenBrainzApiException implements Exception {
  const ListenBrainzApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ListenBrainzApiException($statusCode, $message)';
}
