/// Spotify refused to read or change Liked Songs: the session was made
/// before PlayTier asked for the library scopes (v1.3, FR-16.2). Logging
/// out and in again fixes it.
class LikedSongsAccessException implements Exception {
  const LikedSongsAccessException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'LikedSongsAccessException($statusCode)';
}
