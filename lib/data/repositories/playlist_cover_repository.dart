import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../../domain/engines/cover_encoder.dart';
import '../../domain/models/result.dart';
import '../../l10n/app_text.dart';
import '../services/local/file_service.dart';
import '../services/spotify/spotify_api_exception.dart';
import '../services/spotify/spotify_api_service.dart';
import 'playback_cover_repository.dart';
import 'settings_repository.dart';

/// A playlist whose cover was changed, and its new cover URL (null if
/// Spotify did not give it yet).
typedef CoverChange = ({String playlistId, String? coverUrl});

/// Changes the cover of one of the user's Spotify playlists with an image
/// from the device (the main playlist, permanent subplaylists and the
/// user's own playlists). Spotify only lets the owner do it, with the
/// `ugc-image-upload` scope.
///
/// The Liked page (levels 2–5) is not a Spotify playlist: its cover is
/// kept only on this device ([likedCover], [changeLikedCover]).
///
/// Errors: `FileServiceException` (file) or [CoverException]: invalid
/// image, missing permission (log in again) or upload failed.
class PlaylistCoverRepository {
  PlaylistCoverRepository({
    required this._api,
    required this._files,
    required this._settings,
    Future<String> Function(Uint8List bytes)? encode,
    Future<void> Function(Duration delay)? wait,
  }) : _encode = encode ?? _encodeInIsolate,
       _wait = wait ?? Future<void>.delayed;

  final SpotifyApiService _api;
  final FileService _files;
  final SettingsRepository _settings;
  final Future<String> Function(Uint8List bytes) _encode;
  final Future<void> Function(Duration delay) _wait;

  final _changes = StreamController<CoverChange>.broadcast();

  /// Spotify answers "202 Accepted" and processes the image afterwards:
  /// the new URL is read a few times, at most 3 extra calls.
  static const checks = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 3),
  ];

  static Future<String> _encodeInIsolate(Uint8List bytes) =>
      Isolate.run(() => CoverEncoder.encode(bytes));

  /// [CoverChange.playlistId] of the Liked page's cover.
  static const likedPageId = 'liked-page';

  /// Every cover changed, so Home can reload its cards.
  Stream<CoverChange> get changes => _changes.stream;

  /// Asks for a JPEG/PNG and uploads it as the cover of [playlistId].
  /// Ok(null) when the dialog is cancelled. [currentCoverUrl] tells the
  /// new URL from the old one.
  Future<Result<CoverChange?>> changeCover(
    String playlistId, {
    String? currentCoverUrl,
  }) async {
    try {
      final cover = await _pickEncoded();
      if (cover == null) return const Result.ok(null);
      await _api.uploadPlaylistCover(playlistId, cover);

      final coverUrl = await _newCoverUrl(playlistId, currentCoverUrl);
      if (coverUrl != null &&
          await _settings.getMainPlaylistId() == playlistId) {
        final info = await _settings.getMainPlaylistInfo();
        await _settings.setMainPlaylistInfo(
          name: info.name ?? '',
          coverUrl: coverUrl,
        );
      }
      final change = (playlistId: playlistId, coverUrl: coverUrl);
      _changes.add(change);
      return Result.ok(change);
    } on SpotifyApiException catch (e) {
      final kind = e.statusCode == 401 || e.statusCode == 403
          ? CoverErrorKind.missingPermission
          : CoverErrorKind.uploadFailed;
      return Result.error(CoverException(kind, '$e'));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// The Liked page's own cover (JPEG bytes), or null for the default.
  Future<Uint8List?> likedCover() async {
    final saved = await _settings.getLikedCover();
    return saved == null ? null : base64Decode(saved);
  }

  /// Asks for a JPEG/PNG and makes it the Liked page's cover (only on this
  /// device). Ok(null) when cancelled; otherwise the new cover.
  Future<Result<Uint8List?>> changeLikedCover() async {
    try {
      final cover = await _pickEncoded();
      if (cover == null) return const Result.ok(null);
      await _settings.setLikedCover(cover);
      _changes.add((playlistId: likedPageId, coverUrl: null));
      return Result.ok(base64Decode(cover));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Back to the default cover of the Liked page.
  Future<Result<void>> removeLikedCover() async {
    try {
      await _settings.setLikedCover(null);
      _changes.add((playlistId: likedPageId, coverUrl: null));
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Base64 JPEG cover of an image the user picks; null when cancelled.
  /// Throws [CoverException] for an invalid image.
  Future<String?> _pickEncoded() async {
    final file = await _files.pickImage(
      title: AppText.current.coverChooseImage,
    );
    if (file == null) return null;
    try {
      return await _encode(file.bytes);
    } on FormatException catch (e) {
      throw CoverException(CoverErrorKind.invalidImage, e.message);
    }
  }

  /// The cover URL once it is not [old] any more; null if it did not
  /// change in time or could not be read (the upload still worked).
  Future<String?> _newCoverUrl(String playlistId, String? old) async {
    for (final delay in checks) {
      await _wait(delay);
      try {
        final url = (await _api.getPlaylistInfo(playlistId)).imageUrl;
        if (url != null && url != old) return url;
      } on Exception catch (e) {
        debugPrint('New playlist cover not read: $e');
        return null;
      }
    }
    return null;
  }

  Future<void> dispose() => _changes.close();
}
