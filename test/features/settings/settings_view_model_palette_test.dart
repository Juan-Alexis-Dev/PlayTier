import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/domain/models/app_language.dart';
import 'package:playtier/domain/models/app_theme_mode.dart';
import 'package:playtier/app/theme/preset_palettes.dart';
import 'package:playtier/data/repositories/palette_import_exception.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/repositories/theme_repository.dart';
import 'package:playtier/domain/models/palette.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/settings/settings_view_model.dart';

class MockSettings extends Mock implements SettingsRepository {}

class MockThemes extends Mock implements ThemeRepository {}

const night = Palette(name: 'Night', seed: 0xFF12C66B);

void main() {
  late MockSettings settings;
  late MockThemes themes;
  late SettingsViewModel vm;

  setUpAll(() {
    registerFallbackValue(night);
    registerFallbackValue(<String>{});
  });

  setUp(() {
    settings = MockSettings();
    themes = MockThemes();
    when(() => settings.getPaletteName()).thenAnswer((_) async => null);
    when(() => settings.isOnboardingDone()).thenAnswer((_) async => true);
    when(() => settings.isLyricsEnabled()).thenAnswer((_) async => true);
    when(() => settings.getLanguage())
        .thenAnswer((_) async => AppLanguage.system);
    when(
      () => settings.getThemeMode(),
    ).thenAnswer((_) async => AppThemeMode.system);
    when(() => settings.setPaletteName(any())).thenAnswer((_) async {});
    when(() => themes.getImported()).thenAnswer((_) async => const []);
    vm = SettingsViewModel(settings, themes: themes);
  });
  tearDown(() => vm.dispose());

  test('load restores an imported palette by name', () async {
    when(() => settings.getPaletteName()).thenAnswer((_) async => 'Night');
    when(() => themes.getImported()).thenAnswer((_) async => [night]);

    await vm.load();

    expect(vm.palette, night);
    expect(vm.palettes, [...PresetPalettes.all, night]);
    expect(vm.isImported(night), isTrue);
    expect(vm.isImported(PresetPalettes.blue), isFalse);
  });

  test('load falls back to the default for an unknown name', () async {
    when(() => settings.getPaletteName()).thenAnswer((_) async => 'Gone');
    await vm.load();
    expect(vm.palette, PresetPalettes.defaultPalette);
  });

  test('selectPalette applies and saves', () async {
    await vm.selectPalette(PresetPalettes.coral);
    expect(vm.palette, PresetPalettes.coral);
    verify(() => settings.setPaletteName('Coral')).called(1);
  });

  test('import applies the new palette and reserves built-in names', () async {
    when(() => themes.importPalette(reservedNames: any(named: 'reservedNames')))
        .thenAnswer((_) async => const Result.ok(night));
    when(() => themes.getImported()).thenAnswer((_) async => [night]);

    final outcome = await vm.importPalette();

    expect(outcome?.failed, isFalse);
    expect(vm.palette, night);
    expect(vm.palettes.last, night);
    final reserved =
        verify(
              () => themes.importPalette(
                reservedNames: captureAny(named: 'reservedNames'),
              ),
            ).captured.single
            as Set<String>;
    expect(reserved, containsAll(['Green', 'Purple', 'Blue']));
  });

  test('import cancelled returns null and changes nothing', () async {
    when(() => themes.importPalette(reservedNames: any(named: 'reservedNames')))
        .thenAnswer((_) async => const Result.ok(null));
    expect(await vm.importPalette(), isNull);
    expect(vm.palette, PresetPalettes.defaultPalette);
  });

  test('import errors are joined for the dialog', () async {
    when(() => themes.importPalette(reservedNames: any(named: 'reservedNames')))
        .thenAnswer(
          (_) async => const Result.error(
            PaletteImportException(['"name" is required.', 'Bad seed.']),
          ),
        );

    final outcome = await vm.importPalette();

    expect(outcome?.failed, isTrue);
    expect(outcome?.message, '"name" is required.\nBad seed.');
  });

  test('export reports where it was saved', () async {
    when(() => themes.exportPalette(any()))
        .thenAnswer((_) async => const Result.ok('/home/me/p.json'));
    final outcome = await vm.exportPalette(PresetPalettes.green);
    expect(outcome, (failed: false, message: 'Saved to /home/me/p.json'));
  });

  test('deleting the active palette goes back to the default', () async {
    when(() => settings.getPaletteName()).thenAnswer((_) async => 'Night');
    when(() => themes.getImported()).thenAnswer((_) async => [night]);
    await vm.load();
    when(() => themes.deleteImported('Night'))
        .thenAnswer((_) async => const Result.ok(null));
    when(() => themes.getImported()).thenAnswer((_) async => const []);

    expect(await vm.deletePalette(night), isNull);
    expect(vm.palette, PresetPalettes.defaultPalette);
    expect(vm.palettes, PresetPalettes.all);
    verify(() => settings.setPaletteName('Green')).called(1);
  });
}
