import 'package:flutter/foundation.dart';

import '../../domain/models/api_keys.dart';
import '../../domain/models/result.dart';
import '../services/listenbrainz/listenbrainz_service.dart';
import '../services/local/secure_storage_service.dart';
import 'api_key_exception.dart';

/// The user's API keys (Spotify Client ID, ListenBrainz token), kept in
/// secure storage.
///
/// Keys compiled in from `config.json` are only defaults: a key saved by
/// the user wins, and a removed key is stored as an empty string, so the
/// default does not come back. Services read the current value on every
/// request, so a change applies at once.
class ApiKeysRepository {
  ApiKeysRepository({
    required this._storage,
    required this._listenBrainz,
    String defaultSpotifyClientId = '',
    String defaultListenBrainzToken = '',
  })  : _defaults = ApiKeys(
          spotifyClientId: defaultSpotifyClientId,
          listenBrainzToken: defaultListenBrainzToken,
        ),
        _keys = ValueNotifier(
          ApiKeys(
            spotifyClientId: defaultSpotifyClientId,
            listenBrainzToken: defaultListenBrainzToken,
          ),
        );

  static const spotifyStorageKey = 'api_keys.spotify_client_id';
  static const listenBrainzStorageKey = 'api_keys.listenbrainz_token';

  final SecureStorageService _storage;

  /// Checks a token before saving it; null in tests.
  final ListenBrainzService? _listenBrainz;
  final ApiKeys _defaults;
  final ValueNotifier<ApiKeys> _keys;

  /// Current keys; notifies on every change (Settings, Discover).
  ValueListenable<ApiKeys> get keys => _keys;
  ApiKeys get current => _keys.value;

  /// Reads the saved keys (call once at startup).
  Future<void> load() async {
    _keys.value = ApiKeys(
      spotifyClientId:
          await _read(spotifyStorageKey) ?? _defaults.spotifyClientId,
      listenBrainzToken:
          await _read(listenBrainzStorageKey) ?? _defaults.listenBrainzToken,
    );
  }

  /// Saves the Spotify Client ID after checking its format (32 hex
  /// characters). Spotify can only really check it at login.
  Future<Result<void>> saveSpotifyClientId(String value) async {
    final id = value.trim();
    if (!ApiKeys.isValidSpotifyClientId(id)) {
      return const Result.error(
        ApiKeyException(
          'This is not a Client ID: it has 32 letters and numbers (0–9, '
          'a–f). Copy it from your app in the Spotify Dashboard.',
        ),
      );
    }
    try {
      await _storage.write(spotifyStorageKey, id);
    } on Exception catch (e) {
      return Result.error(e);
    }
    _keys.value = current.copyWith(spotifyClientId: id);
    return const Result.ok(null);
  }

  /// Saves the ListenBrainz token after ListenBrainz accepts it.
  Future<Result<void>> saveListenBrainzToken(String value) async {
    final token = value.trim();
    if (token.isEmpty) {
      return const Result.error(
        ApiKeyException('Paste your ListenBrainz token first.'),
      );
    }
    try {
      final valid = await _listenBrainz?.validateToken(token) ?? true;
      if (!valid) {
        return const Result.error(
          ApiKeyException(
            'ListenBrainz did not accept this token. Copy it again from '
            'listenbrainz.org → Settings → User token.',
          ),
        );
      }
      await _storage.write(listenBrainzStorageKey, token);
    } on Exception catch (e) {
      return Result.error(e);
    }
    _keys.value = current.copyWith(listenBrainzToken: token);
    return const Result.ok(null);
  }

  /// Removes the ListenBrainz token: Discover turns off.
  Future<Result<void>> removeListenBrainzToken() async {
    try {
      await _storage.write(listenBrainzStorageKey, '');
    } on Exception catch (e) {
      return Result.error(e);
    }
    _keys.value = current.copyWith(listenBrainzToken: '');
    return const Result.ok(null);
  }

  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key);
    } on Exception {
      // Unreadable storage (e.g. no keyring): fall back to the default.
      return null;
    }
  }
}
