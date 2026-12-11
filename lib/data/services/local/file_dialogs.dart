import 'dart:typed_data';

/// A file chosen in the open dialog: its name, its size when the platform
/// knows it, and a way to read it.
typedef ChosenFile = ({
  String name,
  int? length,
  Future<Uint8List> Function() readBytes,
});

/// The system open/save dialogs, as `FileService` needs them.
///
/// The app uses `FilePickerDialogs` (the `file_picker` plugin); tests use
/// a fake, so `FileService` is tested without a real dialog.
abstract interface class FileDialogs {
  /// Asks for one JSON file. Null when the user cancels.
  Future<ChosenFile?> pickJson({required String title});

  /// Asks for one JPEG or PNG image. Null when the user cancels.
  Future<ChosenFile?> pickImage({required String title});

  /// Asks where to save [bytes] as [fileName] and writes them. Returns
  /// where it was saved (a path, or a URI on Android), or null when the
  /// user cancels.
  Future<String?> saveJson({
    required String title,
    required String fileName,
    required Uint8List bytes,
  });
}
