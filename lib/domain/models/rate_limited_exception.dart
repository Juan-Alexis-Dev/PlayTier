/// An external service (Spotify or Last.fm) is limiting this app's
/// requests for now; trying again later works.
class RateLimitedException implements Exception {
  const RateLimitedException(this.service);

  /// `Spotify` or `Last.fm`.
  final String service;

  @override
  String toString() => 'RateLimitedException($service)';
}