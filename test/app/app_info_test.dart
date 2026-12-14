import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/app/app_info.dart';

/// The update check (FR-23) compares releases with [AppInfo.version]: it
/// must be the version in pubspec.yaml.
void main() {
  test('AppInfo.version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*([0-9.]+)',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match?.group(1), AppInfo.version);
  });
}
