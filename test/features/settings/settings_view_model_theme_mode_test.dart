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

  setUpAll(() => registerFallbackValue(AppThemeMode.system));

  setUp(() {
    settings = MockSettings();
    final themes = MockThemes();
    when(() => settings.getPaletteName()).thenAnswer((_) async => null);
    when(() => settings.isOnboardingDone()).thenAnswer((_) async => true);
    when(() => settings.isLyricsEnabled()).thenAnswer((_) async => true);
    when(
      () => settings.getLanguage(),
    ).thenAnswer((_) async => AppLanguage.system);
    when(
      () => settings.getThemeMode(),
    ).thenAnswer((_) async => AppThemeMode.light);
    when(() => settings.setThemeMode(any())).thenAnswer((_) async {});
    when(() => themes.getImported()).thenAnswer((_) async => const []);
    vm = SettingsViewModel(settings, themes: themes);
  });
  tearDown(() => vm.dispose());

  test('loads the saved mode (FR-15.1)', () async {
    expect(vm.themeMode, AppThemeMode.system);
    await vm.load();
    expect(vm.themeMode, AppThemeMode.light);
  });

  test('a new mode applies at once and is saved', () async {
    await vm.load();
    var notified = 0;
    vm.addListener(() => notified++);

    await vm.setThemeMode(AppThemeMode.dark);

    expect(vm.themeMode, AppThemeMode.dark);
    expect(notified, 1);
    verify(() => settings.setThemeMode(AppThemeMode.dark)).called(1);

    // The same mode again: nothing to do.
    await vm.setThemeMode(AppThemeMode.dark);
    verifyNever(() => settings.setThemeMode(any()));
  });
}
