import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'file_dialogs.dart';

/// [FileDialogs] with the `file_picker` plugin (v13: static API).
///
/// Linux needs `zenity` (or `kdialog`) installed for the dialogs.
/// Android ignores the `.json` filter on many devices, so it shows every
/// file; the content is validated by whoever reads it.
class FilePickerDialogs implements FileDialogs {
  const FilePickerDialogs();

  @override
  Future<ChosenFile?> pickJson({required String title}) async {
    final file = await FilePicker.pickFile(
      dialogTitle: title,
      type: Platform.isAndroid ? FileType.any : FileType.custom,
      allowedExtensions: Platform.isAndroid ? null : const ['json'],
    );
    if (file == null) return null;
    return (
      name: file.name,
      length: file.lengthSync(),
      readBytes: file.readAsBytes,
    );
  }

  @override
  Future<ChosenFile?> pickImage({required String title}) async {
    final file = await FilePicker.pickFile(
      dialogTitle: title,
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
    );
    if (file == null) return null;
    return (
      name: file.name,
      length: file.lengthSync(),
      readBytes: file.readAsBytes,
    );
  }

  @override
  Future<String?> saveJson({
    required String title,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final uri = await FilePicker.saveFile(
      dialogTitle: title,
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
    );
    if (uri == null) return null;
    return uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
  }
}
