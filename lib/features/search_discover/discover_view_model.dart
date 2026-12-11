import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/discover_parameter_repository.dart';
import '../../data/repositories/discover_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../domain/engines/playlist_name_generator.dart';
import '../../domain/engines/virtual_playlists.dart';
import '../../domain/models/discover_mode.dart';
import '../../domain/models/discover_parameter.dart';
import '../../domain/models/filter_criteria.dart';
import '../../domain/models/playlist_draft.dart';
import '../../domain/models/result.dart';
import '../../shared/error_message.dart' as shared;

/// State of Discover (FR-10): which mode is running, the last error and
/// the own-parameter chips (FR-10.5). A successful run returns a
/// [PlaylistDraft] for the preview.
///
/// Call [init] once to load the artists and genres used as suggestions.
/// With [parameters], [searchSuggestions] also offers artists and genres
/// from MusicBrainz that are not in the library (v0.8).
class DiscoverViewModel extends ChangeNotifier {
  DiscoverViewModel({
    required this._discover,
    required this._library,
    this._parameters,
    DateTime Function()? clock,
    Future<void> Function(Duration)? delay,
  }) : _clock = clock ?? DateTime.now,
       _delay = delay ?? Future<void>.delayed;

  final DiscoverRepository _discover;
  final LibraryRepository _library;
  final DiscoverParameterRepository? _parameters;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _delay;

  /// Wait after the last key before asking MusicBrainz.
  static const searchDebounce = Duration(milliseconds: 600);

  /// Shorter queries only search the library.
  static const minSearchLength = 2;

  /// Wait before the same mode can run again (FR-10.10). Own parameters
  /// count as one mode, whatever the chips.
  static const cooldown = Duration(seconds: 60);

  /// Modes implemented so far; cards of other modes show "Coming soon".
  static const readyModes = {
    DiscoverMode.fromArtists,
    DiscoverMode.fromGenres,
    DiscoverMode.youCouldLike,
    DiscoverMode.toTry,
    DiscoverMode.custom,
  };

  /// The four cards of the 2×2 grid, in order. [DiscoverMode.custom] has
  /// its own input above the cards.
  static const cardModes = [
    DiscoverMode.fromArtists,
    DiscoverMode.fromGenres,
    DiscoverMode.youCouldLike,
    DiscoverMode.toTry,
  ];

  /// Most chips at once (each one means several requests).
  static const maxParameters = 5;

  /// Most suggestions shown under the input.
  static const maxSuggestions = 8;

  static const errorText =
      'Could not get suggestions. Check your connection and try again.';
  static const emptyText = 'No new tracks found. Try another option.';

  /// A service is limiting requests (too many in a short time).
  static String rateLimitedText(String service) =>
      shared.rateLimitedText(service);

  DiscoverMode? _running;
  int _searchId = 0;
  String? _errorMessage;

  StreamSubscription<List<VirtualPlaylist>>? _artistsSub;
  StreamSubscription<List<VirtualPlaylist>>? _genresSub;
  List<DiscoverParameter> _artistOptions = const [];
  List<DiscoverParameter> _genreOptions = const [];
  final List<DiscoverParameter> _selected = [];

  /// When each mode may run again.
  final Map<DiscoverMode, DateTime> _readyAt = {};

  /// Ticks every second while a cooldown is active, so the cards update.
  Timer? _ticker;

  /// False without the ListenBrainz token (Settings → API keys).
  bool get isAvailable => _discover.isAvailable;

  /// Redraws after the user added or removed the token.
  void refreshAvailability() => notifyListeners();

  /// The mode being loaded, or null.
  DiscoverMode? get running => _running;
  bool get busy => _running != null;

  /// Message of the last failed or empty run.
  String? get errorMessage => _errorMessage;

  /// Chosen own parameters, in the order they were added.
  List<DiscoverParameter> get selected => List.unmodifiable(_selected);

  bool get canAddParameter => _selected.length < maxParameters;

  bool isReady(DiscoverMode mode) => readyModes.contains(mode);

  /// Whether [mode] can run now (own parameters needs at least one chip,
  /// and no mode runs during its cooldown).
  bool canRun(DiscoverMode mode) =>
      isAvailable &&
      isReady(mode) &&
      !busy &&
      cooldownLeft(mode) == null &&
      (mode != DiscoverMode.custom || _selected.isNotEmpty);

  /// Time left before [mode] can run again (rounded up to seconds), or
  /// null when it can run.
  Duration? cooldownLeft(DiscoverMode mode) {
    final readyAt = _readyAt[mode];
    if (readyAt == null) return null;
    final left = readyAt.difference(_clock());
    if (left <= Duration.zero) return null;
    return Duration(seconds: (left.inMilliseconds / 1000).ceil());
  }

  /// Listens to the library's artists and genres (most tracks first).
  void init() {
    _artistsSub = _library.watchArtistPlaylists().listen((artists) {
      _artistOptions = [
        for (final a in artists)
          DiscoverParameter.artist(id: a.id, label: a.name),
      ];
    });
    _genresSub = _library.watchGenrePlaylists().listen((genres) {
      _genreOptions = [for (final g in genres) DiscoverParameter.genre(g.id)];
    });
  }

  /// Artists and genres whose name contains [query] (case-insensitive),
  /// not chosen yet. Names that start with it come first; then the order
  /// is artists, then genres, each by number of tracks.
  List<DiscoverParameter> suggestions(String query) {
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return const [];

    final starts = <DiscoverParameter>[];
    final contains = <DiscoverParameter>[];
    for (final option in [..._artistOptions, ..._genreOptions]) {
      if (_selected.contains(option)) continue;
      final label = option.label.toLowerCase();
      if (label.startsWith(text)) {
        starts.add(option);
      } else if (label.contains(text)) {
        contains.add(option);
      }
    }
    return [...starts, ...contains].take(maxSuggestions).toList();
  }

  /// [suggestions] from the library first, then MusicBrainz artists and
  /// genres that are not in the library, and last the typed text as a
  /// genre (any tag works). MusicBrainz is asked [searchDebounce] after
  /// the last key and only for the latest query.
  Future<List<DiscoverParameter>> searchSuggestions(String query) async {
    final local = suggestions(query);
    final text = query.trim();
    final id = ++_searchId;
    final parameters = _parameters;
    if (text.length < minSearchLength) return local;

    var external = const <DiscoverParameter>[];
    if (parameters != null && parameters.isAvailable) {
      await _delay(searchDebounce);
      if (id != _searchId) return local; // A newer query is coming.
      switch (await parameters.search(text)) {
        case Ok(:final value):
          external = value;
        case Error(:final error):
          debugPrint('Discover suggestions failed: $error');
      }
      if (id != _searchId) return local;
    }

    // Same name and kind = same parameter (library ids are Spotify ids).
    String key(DiscoverParameter p) =>
        '${p.kind.name}:${p.label.toLowerCase()}';
    final seen = {
      for (final p in [...local, ..._selected]) key(p),
    };
    // The text as a genre, unless it is the name of a suggested artist
    // (e.g. "bad bunny" is an artist, not a genre).
    final lower = text.toLowerCase();
    final isArtistName = [
      ...local,
      ...external,
    ].any((p) => p.isArtist && p.label.toLowerCase() == lower);
    final merged = [...local];
    for (final p in [
      ...external,
      if (!isArtistName) DiscoverParameter.genre(lower),
    ]) {
      if (merged.length >= maxSuggestions) break;
      if (seen.add(key(p))) merged.add(p);
    }
    return merged;
  }

  void addParameter(DiscoverParameter parameter) {
    if (!canAddParameter || _selected.contains(parameter)) return;
    _selected.add(parameter);
    notifyListeners();
  }

  void removeParameter(DiscoverParameter parameter) {
    if (_selected.remove(parameter)) notifyListeners();
  }

  /// Provisional name from the chips, e.g. `Rock · Muse + Radiohead`.
  String get ownParametersName {
    final artists = [
      for (final p in _selected)
        if (p.isArtist) p,
    ];
    return PlaylistNameGenerator.generate(
      FilterCriteria(
        genres: {
          for (final p in _selected)
            if (!p.isArtist) p.id,
        },
        artistIds: {for (final p in artists) p.id},
      ),
      artistNames: {for (final p in artists) p.id: p.label},
    );
  }

  /// Runs [mode]. Returns the draft to preview, or null when it failed,
  /// found nothing (see [errorMessage]) or cannot run now.
  Future<PlaylistDraft?> run(DiscoverMode mode) async {
    if (!canRun(mode)) return null;
    _running = mode;
    _errorMessage = null;
    notifyListeners();

    final result = await _load(mode);
    PlaylistDraft? draft;
    switch (result) {
      case Ok(:final value) when value.tracks.isNotEmpty:
        draft = mode == DiscoverMode.custom
            ? value.copyWith(name: ownParametersName)
            : value;
      case Ok():
        _errorMessage = emptyText;
      case Error(:final error):
        debugPrint('Discover $mode failed: $error');
        // Rate limit (which service), no network or an invalid
        // ListenBrainz token get their own text.
        _errorMessage = shared.describeError(error, fallback: errorText);
    }

    _running = null;
    // Every finished run uses requests, whatever its result.
    _readyAt[mode] = _clock().add(cooldown);
    _startTicker();
    notifyListeners();
    return draft;
  }

  void _startTicker() {
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      final now = _clock();
      _readyAt.removeWhere((_, readyAt) => !readyAt.isAfter(now));
      if (_readyAt.isEmpty) {
        _ticker?.cancel();
        _ticker = null;
      }
      notifyListeners();
    });
  }

  Future<Result<PlaylistDraft>> _load(DiscoverMode mode) {
    return switch (mode) {
      DiscoverMode.fromArtists => _discover.newFromYourArtists(),
      DiscoverMode.fromGenres => _discover.newFromYourGenres(),
      DiscoverMode.youCouldLike => _discover.musicYouCouldLike(),
      DiscoverMode.toTry => _discover.musicToTry(),
      DiscoverMode.custom => _discover.fromOwnParameters(
        artists: [
          for (final p in _selected)
            if (p.isArtist) p.label,
        ],
        genres: [
          for (final p in _selected)
            if (!p.isArtist) p.id,
        ],
      ),
    };
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _artistsSub?.cancel();
    _genresSub?.cancel();
    super.dispose();
  }
}
