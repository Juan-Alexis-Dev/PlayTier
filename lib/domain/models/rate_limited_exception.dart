/// An external service (Spotify, ListenBrainz or MusicBrainz) is limiting
/// this app's requests for now; trying again later works.
class RateLimitedException implements Exception {
  const RateLimitedException(this.service);

  /// `Spotify`, `ListenBrainz` or `MusicBrainz`.
  final String service;

  @override
  String toString() => 'RateLimitedException($service)';
}
