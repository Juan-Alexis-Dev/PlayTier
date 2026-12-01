import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/app/router.dart';
import 'package:playtier/data/repositories/levels_backup_repository.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/playback_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/repositories/theme_repository.dart';
import 'package:playtier/features/player/player_view_model.dart';
import 'package:playtier/features/settings/settings_view_model.dart';
import 'package:provider/provider.dart';

class MockPlayback extends Mock implements PlaybackRepository {}

class MockLevels extends Mock implements LevelsRepository {}

class MockLibrary extends Mock implements LibraryRepository {}

class MockSettings extends Mock implements SettingsRepository {}

class MockThemes extends Mock implements ThemeRepository {}

class MockLevelsBackup extends Mock implements LevelsBackupRepository {}

void main() {
  // Tests the shell only: no login redirect, and only the PlayerViewModel
  // the mini-player needs (logged out, so nothing plays and it is hidden)
  // and the SettingsViewModel of the Settings tab (defaults, not loaded).
  // Starts on Settings because Home needs more repositories (HomeViewModel).
  Future<void> pumpShell(WidgetTester tester, {Size? size}) async {
    if (size != null) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }
    final router = createRouter(initialLocation: AppRoutes.settings);
    addTearDown(router.dispose);
    final loggedIn = ValueNotifier(false);
    addTearDown(loggedIn.dispose);
    // Genres and Artists tabs read their cards from the library.
    final library = MockLibrary();
    when(library.watchGenrePlaylists).thenAnswer((_) => Stream.value(const []));
    when(library.watchArtistPlaylists)
        .thenAnswer((_) => Stream.value(const []));
    final player = PlayerViewModel(
      playback: MockPlayback(),
      levels: MockLevels(),
      library: library,
      loggedIn: loggedIn,
    )..init();
    addTearDown(player.dispose);
    final settings = SettingsViewModel(MockSettings(), themes: MockThemes());
    addTearDown(settings.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<LibraryRepository>.value(value: library),
          Provider<LevelsBackupRepository>.value(value: MockLevelsBackup()),
          ChangeNotifierProvider.value(value: player),
          ChangeNotifierProvider.value(value: settings),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts on the initial location', (tester) async {
    await pumpShell(tester);

    expect(find.text('Import palette'), findsOneWidget);
  });

  testWidgets('uses a bottom bar on narrow screens', (tester) async {
    await pumpShell(tester, size: const Size(400, 800));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('uses a navigation rail on wide screens', (tester) async {
    await pumpShell(tester, size: const Size(1200, 800));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('switches tabs', (tester) async {
    await pumpShell(tester, size: const Size(400, 800));

    await tester.tap(find.byIcon(Icons.category_outlined));
    await tester.pumpAndSettle();

    // Hint of the Browse search bar.
    expect(find.text('Search genres'), findsOneWidget);
  });
}