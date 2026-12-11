import 'dart:convert';
import 'dart:typed_data';

import 'file_dialogs.dart';
import 'file_service_exception.dart';

/// A JSON file read from disk: its name and its text (not parsed yet).
typedef JsonFile = ({String name, String text});

/// An image read from disk: its name and its bytes (not decoded yet).
typedef ImageFile = ({String name, Uint8List bytes});

/// Picks and saves JSON files (palettes FR-15, levels file FR-3.5) and
/// picks images (playback playlist cover).
///
/// Only moves text: parsing and validation belong to whoever uses it
/// (`PaletteValidator`, `LevelsBackupCodec`). Throws
/// [FileServiceException]; a cancelled dialog is not an error (null).
class FileService {
  FileService(this._dialogs);

  final FileDialogs _dialogs;

  /// Larger files are refused: a palette or levels file is a few KB.
  static const maxBytes = 1024 * 1024;

  /// Asks for a JSON file and returns its text, or null when cancelled.
  Future<JsonFile?> pickJson({String title = 'Choose a JSON file'}) async {
    final picked = await _dialogs.pickJson(title: title);
    if (picked == null) return null;

    // Refuse big files before reading them, when the size is known.
    final length = picked.length;
    if (length != null && length > maxBytes) throw _tooLarge;

    final Uint8List bytes;
    try {
      bytes = await picked.readBytes();
    } on Exception {
      throw const FileServiceException(
        FileErrorKind.io,
        'Could not read the file.',
      );
    }
    if (bytes.length > maxBytes) throw _tooLarge;
    return (name: picked.name, text: _decode(bytes));
  }

  /// Larger images are refused (a phone photo is 3–8 MB).
  static const maxImageBytes = 20 * 1024 * 1024;

  /// Asks for a JPEG or PNG image and returns its bytes, or null when
  /// cancelled. Decoding and checking the format is done by the caller.
  Future<ImageFile?> pickImage({String title = 'Choose an image'}) async {
    final picked = await _dialogs.pickImage(title: title);
    if (picked == null) return null;

    final length = picked.length;
    if (length != null && length > maxImageBytes) throw _tooLarge;

    final Uint8List bytes;
    try {
      bytes = await picked.readBytes();
    } on Exception {
      throw const FileServiceException(
        FileErrorKind.io,
        'Could not read the file.',
      );
    }
    if (bytes.length > maxImageBytes) throw _tooLarge;
    return (name: picked.name, bytes: bytes);
  }

  /// Asks where to save [json] and writes it. [fileName] gets `.json` if
  /// it lacks it. Returns where it was saved, or null when cancelled.
  Future<String?> saveJson({
    required String fileName,
    required String json,
    String title = 'Save as',
  }) async {
    final name = fileName.toLowerCase().endsWith('.json')
        ? fileName
        : '$fileName.json';
    try {
      return await _dialogs.saveJson(
        title: title,
        fileName: name,
        bytes: Uint8List.fromList(utf8.encode(json)),
      );
    } on Exception {
      throw const FileServiceException(
        FileErrorKind.io,
        'Could not save the file.',
      );
    }
  }

  static const _tooLarge = FileServiceException(
    FileErrorKind.tooLarge,
    'The file is too large.',
  );

  /// UTF-8 text without a byte order mark (Windows editors add one).
  static String _decode(Uint8List bytes) {
    try {
      final text = utf8.decode(bytes);
      return text.startsWith('﻿') ? text.substring(1) : text;
    } on FormatException {
      throw const FileServiceException(
        FileErrorKind.notText,
        'The file is not a text file.',
      );
    }
  }
}
