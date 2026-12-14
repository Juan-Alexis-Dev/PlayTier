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
/// Every start searches again, with new random seeds from the list, so
/// nothing found for another list is reused. API limit: a new search runs
/// at most once per [cooldown]; within it, the same list reuses what its
/// last search found and another list waits.
class ShuffleSuggestionsRepository {
  ShuffleSuggestionsRepository({
    required this._discover,
    required this._settings,
    this.cooldown = const Duration(seconds: 60),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DiscoverRepository _discover;
  final SettingsRepository _settings;
  final DateTime Function() _clock;

  /// Time between two new searches (FR-10.10).
  final Duration cooldown;

  DateTime? _lastRun;

  /// The list of the last search and what it found.
  ({int list, List<SearchResult> results})? _last;

  /// Discover needs the ListenBrainz token (FR-19.4).
  bool get isAvailable => _discover.isAvailable;

  /// Suggestions like [tracks] (the list on screen, filters included).
  Future<SuggestionsLoad> load(List<Track> tracks) async {
    final now = _clock();
    final key = Object.hashAllUnordered(tracks.map((t) => t.id));

    final last = _lastRun;
    if (last != null && now.difference(last) < cooldown) {
      final previous = _last;
      if (previous != null && previous.list == key) {
        return _withoutDismissed(previous.results);
      }
      return (
        suggestions: const <SearchResult>[],
        wait: cooldown - now.difference(last),
        error: null,
      );
    }

    _lastRun = now;
    _last = null;
    switch (await _discover.similarTo(tracks)) {
      case Ok(:final value):
        _last = (list: key, results: value);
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
