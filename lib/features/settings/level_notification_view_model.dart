import 'package:flutter/foundation.dart';

import '../../data/repositories/level_notification_repository.dart';
import '../../l10n/app_text.dart';

/// Settings → Notification: the switch of the level notification (FR-22.2).
class LevelNotificationViewModel extends ChangeNotifier {
  LevelNotificationViewModel(this._repo) {
    _repo.enabled.addListener(notifyListeners);
  }

  final LevelNotificationRepository _repo;
  bool _busy = false;

  bool get enabled => _repo.enabled.value;

  /// While Android's permission dialog is open.
  bool get busy => _busy;

  /// Returns a message for a snack bar if Android denied the permission.
  Future<String?> setEnabled(bool enabled) async {
    if (_busy) return null;
    _busy = true;
    notifyListeners();
    final allowed = await _repo.setEnabled(enabled);
    _busy = false;
    notifyListeners();
    return allowed ? null : AppText.current.levelNotificationDenied;
  }

  @override
  void dispose() {
    _repo.enabled.removeListener(notifyListeners);
    super.dispose();
  }
}
