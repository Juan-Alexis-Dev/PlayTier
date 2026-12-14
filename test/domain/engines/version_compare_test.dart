import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/version_compare.dart';

/// Release tags against the installed version (FR-23).
void main() {
  test('a higher major, minor or patch is newer', () {
    expect(VersionCompare.isNewer('v2.0.0', '1.0.0'), isTrue);
    expect(VersionCompare.isNewer('1.4.0', '1.3.9'), isTrue);
    expect(
      VersionCompare.isNewer('1.0.10', '1.0.9'),
      isTrue,
      reason: 'not text',
    );
  });

  test('the same or an older one is not', () {
    expect(VersionCompare.isNewer('v1.0.0', '1.0.0'), isFalse);
    expect(VersionCompare.isNewer('0.9.0', '1.0.0'), isFalse);
  });

  test('build and pre-release labels are ignored', () {
    expect(VersionCompare.isNewer('2.0.0+5', '2.0.0'), isFalse);
    expect(VersionCompare.isNewer('v2.0.0-beta', '1.0.0'), isTrue);
    expect(VersionCompare.parse('2'), [2, 0, 0]);
  });

  test('anything else is never newer', () {
    expect(VersionCompare.isNewer('latest', '1.0.0'), isFalse);
    expect(VersionCompare.isNewer('1.2.3.4', '1.0.0'), isFalse);
  });

  test('the version is shown without "v"', () {
    expect(VersionCompare.display('v2.0.0'), '2.0.0');
    expect(VersionCompare.display('2.0.0'), '2.0.0');
  });
}
