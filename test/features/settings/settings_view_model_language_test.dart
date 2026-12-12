import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/repositories/theme_repository.dart';
import 'package:playtier/domain/models/app_language.dart';
import 'package:playtier/domain/models/app_theme_mode.dart';
import 'package:playtier/features/settings/settings_view_model.dart';

class MockSettings extends Mock implements SettingsRepository {}

class MockThemes extends Mock implements ThemeRepository {}

void main() {
  late MockSettings settings;
  late SettingsViewModel vm;

  setUpAll(() => registerFallbackValue(AppLanguage.system));

  setUp(() {
    settings = MockSettings();
    final themes = MockThemes();
    when(() => settings.getPaletteName()).thenAnswer((_) async => null);
    when(() => settings.isOnboardingDone()).thenAnswer((_) async => true);
    when(() => settings.isLyricsEnabled()).thenAnswer((_) async => true);
    when(() => settings.getLanguage())
        .thenAnswer((_) async => AppLanguage.spanish);
    when(
      () => settings.getThemeMode(),
    ).thenAnswer((_) async => AppThemeMode.system);
    when(() => settings.setLanguage(any())).thenAnswer((_) async {});
    when(() => themes.getImported()).thenAnswer((_) async => const []);
    vm = SettingsViewModel(settings, themes: themes);
  });
  tearDown(() => vm.dispose());

  test('loads the saved language (FR-20.1)', () async {
    expect(vm.language, AppLanguage.system);
    await vm.load();
    expect(vm.language, AppLanguage.spanish);
  });

  test('a new language applies at once and is saved', () async {
    await vm.load();
    var notified = 0;
    vm.addListener(() => notified++);

    await vm.setLanguage(AppLanguage.english);

    expect(vm.language, AppLanguage.english);
    expect(notified, 1);
    verify(() => settings.setLanguage(AppLanguage.english)).called(1);

    // The same language again: nothing to do.
    await vm.setLanguage(AppLanguage.english);
    verifyNever(() => settings.setLanguage(any()));
  });
}
