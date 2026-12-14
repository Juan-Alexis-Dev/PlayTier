import 'package:flutter/foundation.dart';

import '../../data/repositories/update_repository.dart';

/// Settings → About: the new-version notice and its switch (FR-23).
class UpdateViewModel extends ChangeNotifier {
  UpdateViewModel(this._repo) {
    _repo.enabled.addListener(notifyListeners);
    _repo.available.addListener(notifyListeners);
  }

  final UpdateRepository _repo;

  bool get enabled => _repo.enabled.value;

  /// The newer release, or null.
  AvailableUpdate? get update => _repo.available.value;

  Future<void> setEnabled(bool enabled) => _repo.setEnabled(enabled);

  @override
  void dispose() {
    _repo.enabled.removeListener(notifyListeners);
    _repo.available.removeListener(notifyListeners);
    super.dispose();
  }
}
