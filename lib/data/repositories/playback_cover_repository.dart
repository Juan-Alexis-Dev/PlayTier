import 'dart:convert';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../domain/engines/cover_encoder.dart';
import '../../domain/models/result.dart';
import '../services/local/file_service.dart';
import '../services/spotify/spotify_api_exception.dart';
import '../services/spotify/spotify_api_service.dart';
import 'playlist_repository.dart';
import 'settings_repository.dart';
import '../../l10n/app_text.dart';

/// Why the cover could not be imported or uploaded.
enum CoverErrorKind {
  /// Not a JPEG/PNG, or it could not be read.
  invalidImage,

  /// The session lacks the `ugc-image-upload` scope (logged in before
  /// v0.8): log out and in again.
  missingPermission,

  /// Network or Spotify error. The cover is saved; it is uploaded the
  /// next time the playback playlist is written.
  uploadFailed,
}

class CoverException implements Exception {
  const CoverException(this.kind, [this.message]);

  final CoverErrorKind kind;
  final String? message;

  @override
  String toString() => 'CoverException($kind, $message)';
}

/// Cover of the private playback playlist "PlayTier — Playback".
///
/// The default cover is an asset of the app ([loadDefault]); the user can
/// import a JPEG/PNG in Settings and go back to the default. The cover is
/// uploaded to Spotify only when it changed (or the playback playlist was
/// recreated): the uploaded `<playlistId>:<hash>` is saved in settings.
class PlaybackCoverRepository {
  PlaybackCoverRepository({
    required this._api,
    required this._settings,
    required this._files,
    required this._playlists,
    required this._loadDefault,
    Future<String> Function(Uint8List bytes)? encode,
  }) : _encode = encode ?? _encodeInIsolate;

  final SpotifyApiService _api;
  final SettingsRepository _settings;
  final FileService _files;
  final PlaylistRepository _playlists;

  /// Bytes of the default cover (asset, JPEG or PNG).
  final Future<Uint8List> Function() _loadDefault;

  /// Image bytes → base64 JPEG cover ([CoverEncoder]).
  final Future<String> Function(Uint8List bytes) _encode;

  /// Default cover, encoded once per app run.
  Future<String>? _defaultCover;

  /// Playlists already tried in this run: a failed upload is not retried
  /// on every Play/Shuffle.
  final Set<String> _tried = {};

  static Future<String> _encodeInIsolate(Uint8List bytes) =>
      Isolate.run(() => CoverEncoder.encode(bytes));

  /// The cover to use now: the imported one or the default one.
  Future<String> currentCover() async =>
      await _settings.getPlaybackCover() ?? await _defaultEncoded();

  Future<String> _defaultEncoded() async {
    final pending = _defaultCover ??= _loadDefault().then(_encode);
    try {
      return await pending;
    } on Object {
      _defaultCover = null; // Try again next time.
      rethrow;
    }
  }

  /// JPEG bytes of the current cover, for the Settings preview.
  Future<Uint8List> currentCoverBytes() async =>
      base64Decode(await currentCover());

  /// Whether the user imported a cover.
  Future<bool> hasCustomCover() async =>
      await _settings.getPlaybackCover() != null;

  /// Uploads the current cover to [playlistId] if it is not there yet.
  /// Called after the playback playlist is written; errors are only
  /// logged (the music keeps playing).
  Future<void> ensureUploaded(String playlistId) async {
    if (!_tried.add(playlistId)) return;
    final result = await _upload(playlistId);
    if (result case Error(:final error)) {
      debugPrint('Playback cover not uploaded: $error');
    }
  }

  /// Asks for a JPEG/PNG, saves it as the cover and uploads it.
  /// `Ok(false)` when the dialog is cancelled.
  ///
  /// Errors: [FileServiceException] (file), [CoverException] (invalid
  /// image; or saved but not uploaded).
  Future<Result<bool>> importCover() async {
    try {
      final file = await _files.pickImage(
        title: AppText.current.coverChooseImage,
      );
      if (file == null) return const Result.ok(false);

      final String cover;
      try {
        cover = await _encode(file.bytes);
      } on FormatException catch (e) {
        return Result.error(
          CoverException(CoverErrorKind.invalidImage, e.message),
        );
      }
      await _settings.setPlaybackCover(cover);
      return switch (await _uploadNow()) {
        Ok() => const Result.ok(true),
        Error(:final error) => Result.error(error),
      };
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Goes back to the default cover and uploads it.
  Future<Result<void>> useDefault() async {
    try {
      await _settings.setPlaybackCover(null);
      return await _uploadNow();
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Uploads the current cover to the playback playlist (creating it if
  /// needed), after a change in Settings.
  Future<Result<void>> _uploadNow() async {
    final id = await _playlists.ensurePlaybackPlaylist();
    return switch (id) {
      Ok(:final value) => _upload(value),
      Error() => const Result.error(
        CoverException(CoverErrorKind.uploadFailed),
      ),
    };
  }

  Future<Result<void>> _upload(String playlistId) async {
    try {
      final cover = await currentCover();
      final key = '$playlistId:${sha1.convert(utf8.encode(cover))}';
      if (await _settings.getPlaybackCoverUploaded() == key) {
        return const Result.ok(null);
      }
      await _api.uploadPlaylistCover(playlistId, cover);
      await _settings.setPlaybackCoverUploaded(key);
      return const Result.ok(null);
    } on SpotifyApiException catch (e) {
      final kind = e.statusCode == 401 || e.statusCode == 403
          ? CoverErrorKind.missingPermission
          : CoverErrorKind.uploadFailed;
      return Result.error(CoverException(kind, '$e'));
    } on FormatException catch (e) {
      return Result.error(
        CoverException(CoverErrorKind.invalidImage, e.message),
      );
    } on Exception catch (e) {
      return Result.error(CoverException(CoverErrorKind.uploadFailed, '$e'));
    }
  }
}
