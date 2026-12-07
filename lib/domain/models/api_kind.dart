/// External services that need a key from the user (first launch and
/// Settings → API keys).
enum ApiKind {
  /// Client ID of the user's Spotify developer app. Required: login and
  /// playback.
  spotify,

  /// ListenBrainz user token. Optional: only Discover needs it.
  listenBrainz;

  bool get isRequired => this == spotify;
}
