import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Disk cache for cover art (NFR-11), used by `CoverImage`.
///
/// Spotify covers may only be cached temporarily for performance (C-5):
/// files unused for [stalePeriod] are deleted, and at most [maxCovers] are
/// kept (least recently used go first). On Android the index is a sqflite
/// database; on Linux and Windows a JSON file (`flutter_cache_manager`).
/// Downloads run at most 10 at a time, so a fast scroll does not open
/// hundreds of connections at once.
abstract final class CoverCache {
  /// Folder and index name; unique so no other cache touches it.
  static const key = 'playtierCovers';

  static const stalePeriod = Duration(days: 30);

  /// About 2,000 tracks + playlist covers, ~25 KB each at 300 px.
  static const maxCovers = 3000;

  /// Created on first use (the first cover with a URL).
  static final CacheManager instance = CacheManager(
    Config(key, stalePeriod: stalePeriod, maxNrOfCacheObjects: maxCovers),
  );
}
