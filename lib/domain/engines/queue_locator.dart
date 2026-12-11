/// Finds the track playing now in the play queue (FR-18.3, FR-18.4).
/// Pure Dart, no I/O.
///
/// The player only says which track plays, not its position, and a
/// weighted round has several copies of the same track. So the search
/// starts at the last known position ([from]) and tries, in order:
/// 1. [from] itself (same track);
/// 2. the next one (normal "next");
/// 3. the previous one ("previous");
/// 4. the rest forward to the end (skips, or several tracks that played
///    while the app was closed);
/// 5. from the start up to [from] (Spotify repeated the playlist).
abstract final class QueueLocator {
  /// Index of [uri] in [uris], or null when it is not there.
  static int? locate(List<String> uris, String uri, {int from = 0}) {
    if (uris.isEmpty) return null;
    final start = from.clamp(0, uris.length - 1);

    for (final i in [start, start + 1, start - 1]) {
      if (i >= 0 && i < uris.length && uris[i] == uri) return i;
    }
    for (var i = start + 2; i < uris.length; i++) {
      if (uris[i] == uri) return i;
    }
    for (var i = 0; i < start - 1; i++) {
      if (uris[i] == uri) return i;
    }
    return null;
  }
}
