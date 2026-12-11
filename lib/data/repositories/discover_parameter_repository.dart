import 'package:flutter/foundation.dart';

import '../../domain/models/discover_parameter.dart';
import '../../domain/models/result.dart';
import '../services/music_data/music_data_source.dart';

/// Artists and genres (MusicBrainz, through [MusicDataSource]) for the own
/// Discover parameters, also when they are not in the library (FR-10.5,
/// v0.8).
///
/// - Artists: one search per query; the last [cacheSize] queries are kept
///   for [cacheTtl].
/// - Genres: the genre list ([topTagCount] names, common ones first) is
///   read once per run and filtered here.
///
/// External artists have no Spotify id: their id is `external:<name>`
/// (kept as is: only the name is used).
/// Discover only uses the artist name and the genre, so that is enough.
class DiscoverParameterRepository {
  DiscoverParameterRepository({
    required this._musicData,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MusicDataSource? _musicData;
  final DateTime Function() _clock;

  static const cacheSize = 20;
  static const cacheTtl = Duration(minutes: 10);
  static const topTagCount = 3000;
  static const maxArtists = 6;
  static const maxGenres = 4;

  /// Lower-case query → (when it was read, artist names). Map literals
  /// keep insertion order: the first key is the oldest.
  final _artistCache = <String, ({DateTime at, List<String> names})>{};
  Future<List<String>>? _topTags;

  bool get isAvailable => _musicData != null;

  /// Artists, then genres, whose name matches [query]. Genres that start
  /// with the query come first. Empty without a music data source.
  ///
  /// Artists and genres are independent: if one request fails, the other
  /// is still returned (logged). Error only when both fail.
  Future<Result<List<DiscoverParameter>>> search(String query) async {
    final musicData = _musicData;
    final text = query.trim().toLowerCase();
    if (musicData == null || text.isEmpty) return const Result.ok([]);

    // Both requests at once.
    final artistsFuture = _guarded('artist search', _artists(musicData, text));
    final tagsFuture = _guarded('genre list', _tags(musicData));
    final artists = await artistsFuture;
    final tags = await tagsFuture;
    if (artists == null && tags == null) {
      return Result.error(Exception('MusicBrainz did not answer'));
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
          id: 'external:${name.toLowerCase()}',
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
      debugPrint('Music data $method failed: $e');
      return null;
    }
  }

  Future<List<String>> _artists(MusicDataSource musicData, String text) async {
    final now = _clock();
    final cached = _artistCache.remove(text);
    if (cached != null && now.difference(cached.at) < cacheTtl) {
      _artistCache[text] = cached; // Most recent last.
      return cached.names;
    }
    final names = await musicData.searchArtists(text, limit: maxArtists);
    _artistCache[text] = (at: now, names: names);
    while (_artistCache.length > cacheSize) {
      _artistCache.remove(_artistCache.keys.first);
    }
    return names;
  }

  Future<List<String>> _tags(MusicDataSource musicData) async {
    final pending = _topTags ??= musicData.getChartTopTags(limit: topTagCount);
    try {
      return await pending;
    } on Object {
      _topTags = null; // Try again on the next query.
      rethrow;
    }
  }
}
