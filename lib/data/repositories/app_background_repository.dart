import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../../domain/engines/background_encoder.dart';
import '../../domain/models/result.dart';
import '../../l10n/app_text.dart';
import '../services/local/file_service.dart';
import 'playback_cover_repository.dart';
import 'settings_repository.dart';

/// The app background: an image from the device behind every screen.
/// Kept only on this device, as a resized JPEG in the settings table.
///
/// Errors: `FileServiceException` (file), [CoverException] with
/// [CoverErrorKind.invalidImage] (not a JPEG/PNG), or the database error.
class AppBackgroundRepository {
  AppBackgroundRepository({
    required this._settings,
    required this._files,
    Future<String> Function(Uint8List bytes)? encode,
  }) : _encode = encode ?? _encodeInIsolate;

  final SettingsRepository _settings;
  final FileService _files;
  final Future<String> Function(Uint8List bytes) _encode;

  static Future<String> _encodeInIsolate(Uint8List bytes) =>
      Isolate.run(() => BackgroundEncoder.encode(bytes));

  /// The saved image (JPEG bytes), or null for none.
  Future<Uint8List?> load() async {
    final saved = await _settings.getAppBackground();
    return saved == null ? null : base64Decode(saved);
  }

  /// Asks for a JPEG/PNG and saves it. Ok(null) when the dialog is
  /// cancelled; otherwise the new image.
  Future<Result<Uint8List?>> pick() async {
    try {
      final file = await _files.pickImage(
        title: AppText.current.appBackgroundChooseImage,
      );
      if (file == null) return const Result.ok(null);

      final String background;
      try {
        background = await _encode(file.bytes);
      } on FormatException catch (e) {
        return Result.error(
          CoverException(CoverErrorKind.invalidImage, e.message),
        );
      }
      await _settings.setAppBackground(background);
      return Result.ok(base64Decode(background));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> remove() async {
    try {
      await _settings.setAppBackground(null);
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
