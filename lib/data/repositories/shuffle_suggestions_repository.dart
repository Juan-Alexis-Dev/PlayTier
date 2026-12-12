import '../../domain/models/result.dart';
import '../../domain/models/search_result.dart';
import '../../domain/models/track.dart';
import 'discover_repository.dart';
import 'settings_repository.dart';

/// What one smart shuffle start got (FR-19.2): the suggestions; or, when
/// a new search could not run yet, how long to wait; or the error of the
/// search. Without suggestions the round is by levels only.
typedef SuggestionsLoad = ({
  List<SearchResult> suggestions,
  Duration? wait,
  Object? error,
});

/// Suggestions for the smart shuffle (FR-19), like the list on screen:
/// one Discover search seeded with its artists and genres
/// (`DiscoverRepository.similarTo`), minus "Not interested" tracks.
///
/// API limits: a new search runs at most once per [cooldown]. The
/// results of each list are kept for [reuseFor], so shuffling the same
/// list again costs nothing.
class ShuffleSuggestionsRepository {
  ShuffleSuggestionsRepository({
    required this._discover,
    required this._settings,
    this.cooldown = const Duration(seconds: 60),
    this.reuseFor = const Duration(minutes: 30),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DiscoverRepository _discover;
  final SettingsRepository _settings;
  final DateTime Function() _clock;

  /// Time between two new searches (FR-10.10).
  final Duration cooldown;

  /// How long the suggestions of one list are reused.
  final Duration reuseFor;

  DateTime? _lastRun;
  final Map<int, ({DateTime at, List<SearchResult> results})> _byList = {};

  /// Discover needs the ListenBrainz token (FR-19.4).
  bool get isAvailable => _discover.isAvailable;

  /// Suggestions like [tracks] (the list on screen, filters included).
  Future<SuggestionsLoad> load(List<Track> tracks) async {
    final now = _clock();
    final key = Object.hashAllUnordered(tracks.map((t) => t.id));
    _byList.removeWhere((_, v) => now.difference(v.at) >= reuseFor);

    final kept = _byList[key];
    if (kept != null) return _withoutDismissed(kept.results);

    final last = _lastRun;
    if (last != null && now.difference(last) < cooldown) {
      return (
        suggestions: const <SearchResult>[],
        wait: cooldown - now.difference(last),
        error: null,
      );
    }

    _lastRun = now;
    switch (await _discover.similarTo(tracks)) {
      case Ok(:final value):
        _byList[key] = (at: now, results: value);
        return _withoutDismissed(value);
      case Error(:final error):
        return (suggestions: const <SearchResult>[], wait: null, error: error);
    }
  }

  /// "Not interested": never suggested again (FR-19.3).
  Future<void> dismiss(String trackId) =>
      _settings.addDismissedSuggestion(trackId);

  Future<SuggestionsLoad> _withoutDismissed(List<SearchResult> list) async {
    final dismissed = await _settings.getDismissedSuggestions();
    return (
      suggestions: [
        for (final r in list)
          if (!dismissed.contains(r.track.id)) r,
      ],
      wait: null,
      error: null,
    );
  }
}
