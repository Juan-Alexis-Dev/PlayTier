import 'package:flutter/foundation.dart';

import '../../data/repositories/api_keys_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../domain/models/api_kind.dart';
import '../../domain/models/home_playlists_option.dart';
import '../../domain/models/palette.dart';
import '../../domain/models/playlist_summary.dart';
import '../../domain/models/result.dart';
import '../../shared/error_message.dart';
import '../api_keys/api_key_info.dart';
import '../settings/settings_view_model.dart';

/// Onboarding steps, in order (FR-1). The first two ask for the API keys:
/// one screen per API.
enum OnboardingStep {
  spotifyApi,
  listenBrainzApi,
  login,
  mainPlaylist,
  homePlaylists,
  palette;

  /// The API this step asks for, or null.
  ApiKind? get api => switch (this) {
    OnboardingStep.spotifyApi => ApiKind.spotify,
    OnboardingStep.listenBrainzApi => ApiKind.listenBrainz,
    _ => null,
  };
}

/// State of the onboarding flow. Choices are saved only on [finish].
class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel({
    required this._auth,
    required this._keys,
    required this._playlists,
    required this._settings,
  });

  final AuthRepository _auth;
  final ApiKeysRepository _keys;
  final PlaylistRepository _playlists;
  final SettingsViewModel _settings;

  OnboardingStep _step = OnboardingStep.spotifyApi;
  bool _busy = false;
  String? _errorMessage;
  List<PlaylistSummary> _playlistOptions = const [];
  String? _mainPlaylistId;
  HomePlaylistsOption _homePlaylistsOption = HomePlaylistsOption.appOnly;
  late Palette _palette = _settings.palette;

  OnboardingStep get step => _step;
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;
  List<PlaylistSummary> get playlistOptions => _playlistOptions;
  String? get mainPlaylistId => _mainPlaylistId;
  HomePlaylistsOption get homePlaylistsOption => _homePlaylistsOption;
  Palette get palette => _palette;

  /// True when onboarding was finished before: the user logged out or the
  /// Spotify session expired, and only needs to log in again.
  bool get returning => _settings.onboardingDone;

  /// The saved key (or the compiled default) for [kind], to prefill.
  String apiKeyValue(ApiKind kind) => _keys.current.valueOf(kind);

  /// No going back to login once logged in.
  bool get canGoBack => _step.index > OnboardingStep.mainPlaylist.index;

  bool get canGoNext => switch (_step) {
    OnboardingStep.spotifyApi ||
    OnboardingStep.listenBrainzApi ||
    OnboardingStep.login => false,
    OnboardingStep.mainPlaylist => _mainPlaylistId != null,
    OnboardingStep.homePlaylists || OnboardingStep.palette => true,
  };

  /// First launch: one screen per API, then login. Returning users (logged
  /// out, keys saved) go straight to login; an existing session skips it.
  void init() {
    if (_auth.isLoggedIn.value && _keys.current.hasSpotifyClientId) {
      _step = OnboardingStep.mainPlaylist;
      loadPlaylists();
    } else if (returning && _keys.current.hasSpotifyClientId) {
      _step = OnboardingStep.login;
    } else {
      _step = OnboardingStep.spotifyApi;
    }
  }

  /// Saves the key of the current API step and moves on.
  Future<void> saveApiKey(String value) async {
    final kind = _step.api;
    if (kind == null) return;
    _setBusy(true);
    final result = switch (kind) {
      ApiKind.spotify => await _keys.saveSpotifyClientId(value),
      ApiKind.listenBrainz => await _keys.saveListenBrainzToken(value),
    };
    switch (result) {
      case Ok():
        _step = OnboardingStep.values[_step.index + 1];
      case Error(:final error):
        _errorMessage = apiKeyErrorText(error);
    }
    _setBusy(false);
  }

  /// Continues without the optional ListenBrainz token (Discover off).
  void skipApiKey() {
    if (_step != OnboardingStep.listenBrainzApi) return;
    _step = OnboardingStep.login;
    _errorMessage = null;
    notifyListeners();
  }

  /// From the ListenBrainz screen back to Spotify, or from login back to
  /// the keys (e.g. a wrong Client ID).
  void editApiKeys({ApiKind kind = ApiKind.spotify}) {
    if (_auth.isLoggedIn.value) return;
    _step = kind == ApiKind.spotify
        ? OnboardingStep.spotifyApi
        : OnboardingStep.listenBrainzApi;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> login() async {
    _setBusy(true);
    final result = await _auth.login();
    switch (result) {
      case Ok():
        _step = OnboardingStep.mainPlaylist;
        _setBusy(false);
        await loadPlaylists();
      case Error(:final error):
        _errorMessage = describeError(
          error,
          fallback: 'Login failed. Please try again.',
        );
        _setBusy(false);
    }
  }

  Future<void> loadPlaylists() async {
    _setBusy(true);
    final result = await _playlists.getOwnedSpotifyPlaylists();
    switch (result) {
      case Ok(:final value):
        _playlistOptions = value;
        if (value.isEmpty) {
          _errorMessage =
              'You have no playlists of your own. '
              'Create one in Spotify and retry.';
        }
      case Error(:final error):
        _errorMessage = describeError(
          error,
          fallback: 'Could not load your playlists.',
        );
    }
    _setBusy(false);
  }

  void selectMainPlaylist(String id) {
    _mainPlaylistId = id;
    notifyListeners();
  }

  void selectHomePlaylistsOption(HomePlaylistsOption option) {
    _homePlaylistsOption = option;
    notifyListeners();
  }

  /// Applies the palette right away so the user sees it (FR-15.6).
  void selectPalette(Palette palette) {
    _palette = palette;
    _settings.previewPalette(palette);
    notifyListeners();
  }

  void back() {
    if (!canGoBack) return;
    _step = OnboardingStep.values[_step.index - 1];
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> next() async {
    if (!canGoNext) return;
    if (_step == OnboardingStep.palette) return finish();
    _step = OnboardingStep.values[_step.index + 1];
    _errorMessage = null;
    notifyListeners();
  }

  /// Saves the choices; the router then redirects to Home.
  Future<void> finish() async {
    final mainPlaylistId = _mainPlaylistId;
    if (mainPlaylistId == null) return;
    _setBusy(true);
    try {
      await _settings.completeOnboarding(
        mainPlaylistId: mainPlaylistId,
        homePlaylistsOption: _homePlaylistsOption,
        palette: _palette,
      );
    } on Exception {
      _errorMessage = 'Could not save your choices.';
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _busy = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }
}
