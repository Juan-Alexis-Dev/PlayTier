import '../data/repositories/shuffle_suggestions_repository.dart';
import '../l10n/app_text.dart';
import 'error_message.dart';

/// Why a smart shuffle round has no suggestions (FR-19.2), for a short
/// notice; null when it has some (or the start was not smart).
String? smartShuffleNotice(SuggestionsLoad? load) {
  if (load == null) return null;
  final texts = AppText.current;
  if (load.wait case final wait?) {
    return texts.smartShuffleWait(wait.inSeconds + 1);
  }
  if (load.error case final Exception error) {
    return describeError(error, fallback: texts.smartShuffleFailed);
  }
  if (load.error != null) return texts.smartShuffleFailed;
  return load.suggestions.isEmpty ? texts.smartShuffleNone : null;
}
