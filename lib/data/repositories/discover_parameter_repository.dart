import 'package:flutter/foundation.dart';

import '../../domain/models/discover_parameter.dart';
import '../../domain/models/result.dart';
import '../services/lastfm/lastfm_service.dart';

/// Artists and genres from Last.fm for the own Discover parameters, also
/// when they are not in the library (FR-10.5, v0.8).
///
/// - Artists: `artist.search`, one request per query; the last
///   [cacheSize] queries are kept for [cacheTtl].
/// - Genres: Last.fm has no tag search, so the [topTagCount] most used
///   tags (`chart.getTopTags`) are read once per run and filtered here.
///
/// External artists have no Spotify id: their id is `lastfm:<name>`.
/// Discover only uses the artist name and the genre, so that is enough.
class DiscoverParameterRepository {
  DiscoverParameterRepository({
    required this._lastFm,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LastFmService? _lastFm;
  final DateTime Function() _clock;

  static const cacheSize = 20;
  static const cacheTtl = Duration(minutes: 10);
  static const topTagCount = 500;
  static const maxArtists = 6;
  static const maxGenres = 4;

  /// Lower-case query → (when it was read, artist names). Map literals
  /// keep insertion order: the first key is the oldest.
  final _artistCache = <String, ({DateTime at, List<String> names})>{};
  Future<List<String>>? _topTags;

  bool get isAvailable => _lastFm != null;

  /// Artists, then genres, whose name matches [query]. Genres that start
  /// with the query come first. Empty without a Last.fm key.
  ///
  /// Artists and genres are independent: if one request fails, the other
  /// is still returned (logged). Error only when both fail.
  Future<Result<List<DiscoverParameter>>> search(String query) async {
    final lastFm = _lastFm;
    final text = query.trim().toLowerCase();
    if (lastFm == null || text.isEmpty) return const Result.ok([]);

    // Both requests at once.
    final artistsFuture = _guarded('artist.search', _artists(lastFm, text));
    final tagsFuture = _guarded('chart.getTopTags', _tags(lastFm));
    final artists = await artistsFuture;
    final tags = await tagsFuture;
    if (artists == null && tags == null) {
      return Result.error(Exception('Last.fm did not answer'));
    }

    final starts = <String>[];
    final contains = <String>[];
    for (final tag in tags ?? const <String>[]) {
      final name = tag.toLowerCase();
      if (name.startsWith(text)) {
        starts.add(name);
      } else if (name.contains(text)) {
        contains.add(name);
      }
    }
    return Result.ok([
      for (final name in (artists ?? const <String>[]).take(maxArtists))
        DiscoverParameter.artist(
          id: 'lastfm:${name.toLowerCase()}',
          label: name,
        ),
      for (final genre in [...starts, ...contains].take(maxGenres))
        DiscoverParameter.genre(genre),
    ]);
  }

  /// [request]'s value, or null (logged) if it failed.
  static Future<List<String>?> _guarded(
    String method,
    Future<List<String>> request,
  ) async {
    try {
      return await request;
    } on Exception catch (e) {
      debugPrint('Last.fm $method failed: $e');
      return null;
    }
  }

  Future<List<String>> _artists(LastFmService lastFm, String text) async {
    final now = _clock();
    final cached = _artistCache.remove(text);
    if (cached != null && now.difference(cached.at) < cacheTtl) {
      _artistCache[text] = cached; // Most recent last.
      return cached.names;
    }
    final names = await lastFm.searchArtists(text, limit: maxArtists);
    _artistCache[text] = (at: now, names: names);
    while (_artistCache.length > cacheSize) {
      _artistCache.remove(_artistCache.keys.first);
    }
    return names;
  }

  Future<List<String>> _tags(LastFmService lastFm) async {
    final pending = _topTags ??= lastFm.getChartTopTags(limit: topTagCount);
    try {
      return await pending;
    } on Object {
      _topTags = null; // Try again on the next query.
      rethrow;
    }
  }
}