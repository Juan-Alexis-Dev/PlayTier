import 'package:flutter/foundation.dart';

import '../../data/repositories/api_keys_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/models/api_kind.dart';
import '../../domain/models/result.dart';
import 'api_key_info.dart';

/// Settings → API keys → one key: save it, or remove it (optional keys).
class ApiKeyViewModel extends ChangeNotifier {
  ApiKeyViewModel({
    required this.kind,
    required this._keys,
    required this._auth,
  });

  final ApiKind kind;
  final ApiKeysRepository _keys;
  final AuthRepository _auth;

  bool _busy = false;
  String? _error;

  bool get busy => _busy;
  String? get error => _error;

  String get currentValue => _keys.current.valueOf(kind);
  bool get hasValue => currentValue.isNotEmpty;

  /// Saving another Client ID ends the session: tokens belong to one app.
  bool changesSession(String value) =>
      kind == ApiKind.spotify &&
      _auth.isLoggedIn.value &&
      value.trim() != currentValue;

  /// Saves [value]; true on success. A new Spotify Client ID logs out,
  /// and the router opens the login.
  Future<bool> save(String value) async {
    final logout = changesSession(value);
    _setBusy(true);
    final result = switch (kind) {
      ApiKind.spotify => await _keys.saveSpotifyClientId(value),
      ApiKind.listenBrainz => await _keys.saveListenBrainzToken(value),
    };
    switch (result) {
      case Ok():
        if (logout) await _auth.logout();
        _setBusy(false);
        return true;
      case Error(:final error):
        _error = apiKeyErrorText(error);
        _setBusy(false);
        return false;
    }
  }

  /// Removes an optional key; true on success.
  Future<bool> remove() async {
    if (kind.isRequired) return false;
    _setBusy(true);
    final result = await _keys.removeListenBrainzToken();
    if (result case Error(:final error)) {
      _error = apiKeyErrorText(error);
      _setBusy(false);
      return false;
    }
    _setBusy(false);
    return true;
  }

  void _setBusy(bool value) {
    _busy = value;
    if (value) _error = null;
    notifyListeners();
  }
}
