import 'api_kind.dart';

/// The user's API keys. An empty string means "not set".
class ApiKeys {
  const ApiKeys({this.spotifyClientId = '', this.listenBrainzToken = ''});

  final String spotifyClientId;
  final String listenBrainzToken;

  bool get hasSpotifyClientId => spotifyClientId.isNotEmpty;
  bool get hasListenBrainzToken => listenBrainzToken.isNotEmpty;

  String valueOf(ApiKind kind) => switch (kind) {
        ApiKind.spotify => spotifyClientId,
        ApiKind.listenBrainz => listenBrainzToken,
      };

  bool has(ApiKind kind) => valueOf(kind).isNotEmpty;

  /// Spotify Client IDs are 32 hexadecimal characters.
  static bool isValidSpotifyClientId(String value) =>
      RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(value);

  ApiKeys copyWith({String? spotifyClientId, String? listenBrainzToken}) =>
      ApiKeys(
        spotifyClientId: spotifyClientId ?? this.spotifyClientId,
        listenBrainzToken: listenBrainzToken ?? this.listenBrainzToken,
      );

  @override
  bool operator ==(Object other) =>
      other is ApiKeys &&
      other.spotifyClientId == spotifyClientId &&
      other.listenBrainzToken == listenBrainzToken;

  @override
  int get hashCode => Object.hash(spotifyClientId, listenBrainzToken);
}
