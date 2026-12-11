/// Why a JSON file could not be read or written.
enum FileErrorKind { tooLarge, notText, io }

/// Error from `FileService`. [message] is a short English text for the UI.
class FileServiceException implements Exception {
  const FileServiceException(this.kind, this.message);

  final FileErrorKind kind;
  final String message;

  @override
  String toString() => 'FileServiceException(${kind.name}, $message)';
}
