/// The main playlist (FR-1.2): one of the user's playlists, or their
/// Spotify Liked Songs (FR-16).
abstract final class MainPlaylist {
  /// Saved as the main playlist id when it is Liked Songs. Spotify
  /// playlist ids are 22 base-62 characters, so it cannot clash.
  static const likedSongsId = 'liked';

  static bool isLikedSongs(String? id) => id == likedSongsId;
}
