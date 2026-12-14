import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/repositories/update_repository.dart';
import 'package:playtier/data/services/github/github_release_service.dart';
import 'package:playtier/data/services/local/app_database.dart';

class MockGitHub extends Mock implements GitHubReleaseService {}

/// New-version notice from GitHub Releases, at most once a day (FR-23).
void main() {
  late AppDatabase db;
  late SettingsRepository settings;
  late MockGitHub github;
  late DateTime now;
  late UpdateRepository repo;

  const release = (tag: 'v2.0.0', url: 'https://github.com/x/releases/v2');

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
    github = MockGitHub();
    now = DateTime(2026, 12, 13, 20);
    when(github.latestRelease).thenAnswer((_) async => release);
    repo = UpdateRepository(
      service: github,
      settings: settings,
      installedVersion: '1.0.0',
      clock: () => now,
    );
  });
  tearDown(() async {
    repo.dispose();
    await db.close();
  });

  test('a newer release shows the notice', () async {
    await repo.start();

    expect(repo.enabled.value, isTrue, reason: 'on by default');
    expect(repo.available.value?.version, '2.0.0');
    expect(repo.available.value?.url, release.url);
  });

  test('the same version: no notice', () async {
    when(github.latestRelease)
        .thenAnswer((_) async => (tag: 'v1.0.0', url: 'https://github.com/x'));

    await repo.start();

    expect(repo.available.value, isNull);
  });

  test('at most once a day; the saved answer shows meanwhile', () async {
    await repo.start();
    now = now.add(const Duration(hours: 5));

    final again = UpdateRepository(
      service: github,
      settings: settings,
      installedVersion: '1.0.0',
      clock: () => now,
    );
    addTearDown(again.dispose);
    await again.start();

    expect(again.available.value?.version, '2.0.0');
    verify(github.latestRelease).called(1);

    // 25 h after the first check: time for a new one.
    now = now.add(const Duration(hours: 20));
    await again.check();
    verify(github.latestRelease).called(1);
  });

  test('offline keeps the saved answer', () async {
    await repo.start();
    now = now.add(const Duration(days: 2));
    when(github.latestRelease).thenThrow(Exception('offline'));

    await repo.check();

    expect(repo.available.value?.version, '2.0.0');
  });

  test('turned off: no call and no notice', () async {
    await settings.setUpdateCheckEnabled(false);

    await repo.start();

    expect(repo.available.value, isNull);
    verifyNever(github.latestRelease);

    await repo.setEnabled(true);
    expect(repo.available.value?.version, '2.0.0');

    await repo.setEnabled(false);
    expect(repo.available.value, isNull);
    expect(await settings.isUpdateCheckEnabled(), isFalse);
  });
}
