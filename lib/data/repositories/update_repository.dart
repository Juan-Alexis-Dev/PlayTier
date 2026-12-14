import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/engines/version_compare.dart';
import '../services/github/github_release_service.dart';
import 'settings_repository.dart';

/// A newer release than the installed app: its version (`2.0.0`) and the
/// page to download it from.
typedef AvailableUpdate = ({String version, String url});

/// Update check (FR-23): at most once a day reads the latest GitHub
/// Release of the repository and tells whether it is newer than the
/// installed version. The last answer is saved, so the notice also shows
/// on the days without a check, and offline. No Spotify calls.
class UpdateRepository {
  UpdateRepository({
    required this._service,
    required this._settings,
    required this._installedVersion,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final GitHubReleaseService _service;
  final SettingsRepository _settings;
  final String _installedVersion;
  final DateTime Function() _clock;

  /// Time between two checks (FR-23.1).
  static const interval = Duration(days: 1);

  final _enabled = ValueNotifier(false);
  final _available = ValueNotifier<AvailableUpdate?>(null);
  bool _checking = false;

  /// The Settings switch (FR-23.2). On by default.
  ValueListenable<bool> get enabled => _enabled;

  /// The newer release, or null (none, not checked yet, or turned off).
  ValueListenable<AvailableUpdate?> get available => _available;

  /// Reads the setting and checks if it is time. Call once at startup.
  Future<void> start() async {
    _enabled.value = await _settings.isUpdateCheckEnabled();
    await check();
  }

  /// Shows the saved answer, and asks GitHub if the last check is older
  /// than [interval] (or [force]). Errors are only logged: the saved
  /// answer stays.
  Future<void> check({bool force = false}) async {
    if (!_enabled.value || _checking) return;
    _checking = true;
    try {
      final last = await _settings.getLastUpdateCheck();
      if (last != null) _show(last.tag, last.url);
      final now = _clock();
      if (!force && last != null && now.difference(last.at) < interval) {
        return;
      }
      final latest = await _service.latestRelease();
      await _settings.setLastUpdateCheck(
        at: now,
        tag: latest?.tag,
        url: latest?.url,
      );
      _show(latest?.tag, latest?.url);
    } on Exception catch (e) {
      debugPrint('Update check failed: $e');
    } finally {
      _checking = false;
    }
  }

  /// Turns the check on (and checks) or off (and hides the notice).
  Future<void> setEnabled(bool enabled) async {
    _enabled.value = enabled;
    await _settings.setUpdateCheckEnabled(enabled);
    if (enabled) {
      await check();
    } else {
      _available.value = null;
    }
  }

  void _show(String? tag, String? url) {
    _available.value =
        tag != null &&
            url != null &&
            url.isNotEmpty &&
            VersionCompare.isNewer(tag, _installedVersion)
        ? (version: VersionCompare.display(tag), url: url)
        : null;
  }

  void dispose() {
    _enabled.dispose();
    _available.dispose();
  }
}
