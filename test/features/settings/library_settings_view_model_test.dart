import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/auth_repository.dart';
import 'package:playtier/data/repositories/genre_repository.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/domain/models/home_playlists_option.dart';
import 'package:playtier/domain/models/playlist_summary.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/settings/library_settings_view_model.dart';

class MockAuth extends Mock implements AuthRepository {}

class MockSettings extends Mock implements SettingsRepository {}

class MockLibrary extends Mock implements LibraryRepository {}

class MockPlaylists extends Mock implements PlaylistRepository {}

class MockGenres extends Mock implements GenreRepository {}

PlaylistSummary playlist(String id, String name) => PlaylistSummary(
      id: id,
      name: name,
      trackCount: 10,
      type: PlaylistType.spotify,
    );

void main() {
  late MockAuth auth;
  late MockSettings settings;
  late MockLibrary library;
  late MockPlaylists playlists;
  late MockGenres genres;
  late LibrarySettingsViewModel vm;

  final synced = DateTime(2026, 11, 30, 22);

  setUpAll(() => registerFallbackValue(HomePlaylistsOption.appOnly));

  setUp(() async {
    auth = MockAuth();
    settings = MockSettings();
    library = MockLibrary();
    playlists = MockPlaylists();
    genres = MockGenres();

    when(settings.getMainPlaylistId).thenAnswer((_) async => 'm1');
    when(settings.getMainPlaylistInfo)
        .thenAnswer((_) async => (name: 'Everything', coverUrl: null));
    when(settings.getHomePlaylistsOption)
        .thenAnswer((_) async => HomePlaylistsOption.appOnly);
    when(() => settings.setHomePlaylistsOption(any()))
        .thenAnswer((_) async {});
    when(() => settings.setMainPlaylistId(any())).thenAnswer((_) async {});
    when(() => settings.setMainPlaylistInfo(
          name: any(named: 'name'),
          coverUrl: any(named: 'coverUrl'),
        )).thenAnswer((_) async {});
    when(library.getLastSyncedAt).thenAnswer((_) async => synced);
    when(() => library.syncIfChanged(force: any(named: 'force')))
        .thenAnswer((_) async => const Result.ok(true));
    when(genres.enrichMissing).thenAnswer((_) async => const Result.ok(0));
    when(auth.logout).thenAnswer((_) async {});

    vm = LibrarySettingsViewModel(
      auth: auth,
      settings: settings,
      library: library,
      playlists: playlists,
      genres: genres,
    );
    await vm.init();
  });
  tearDown(() => vm.dispose());

  test('init loads main playlist, Home option and last sync', () {
    expect(vm.mainPlaylistId, 'm1');
    expect(vm.mainName, 'Everything');
    expect(vm.homeOption, HomePlaylistsOption.appOnly);
    expect(vm.lastSyncedAt, synced);
  });

  test('syncNow forces a download and enriches genres', () async {
    final later = synced.add(const Duration(minutes: 5));
    when(library.getLastSyncedAt).thenAnswer((_) async => later);

    expect(await vm.syncNow(), 'Main playlist synced.');
    verify(() => library.syncIfChanged(force: true)).called(1);
    verify(genres.enrichMissing).called(1);
    expect(vm.lastSyncedAt, later);
    expect(vm.syncing, isFalse);
  });

  test('syncNow error message, no genre enrichment', () async {
    when(() => library.syncIfChanged(force: any(named: 'force')))
        .thenAnswer((_) async => Result.error(Exception('offline')));

    expect(await vm.syncNow(), 'Could not sync with Spotify.');
    verifyNever(genres.enrichMissing);
  });

  test('setHomeOption saves only changes', () async {
    await vm.setHomeOption(HomePlaylistsOption.includeSpotify);
    await vm.setHomeOption(HomePlaylistsOption.includeSpotify);

    expect(vm.homeOption, HomePlaylistsOption.includeSpotify);
    verify(() => settings
        .setHomePlaylistsOption(HomePlaylistsOption.includeSpotify)).called(1);
  });

  test('loadChoices hides the playback playlist; null on error', () async {
    when(playlists.getOwnedSpotifyPlaylists).thenAnswer((_) async => Result.ok([
          playlist('m1', 'Everything'),
          playlist('pb', PlaylistRepository.playbackPlaylistName),
          playlist('p2', 'Rock'),
        ]));
    final choices = await vm.loadChoices();
    expect(choices?.map((p) => p.id), ['m1', 'p2']);
    expect(vm.loadingChoices, isFalse);

    when(playlists.getOwnedSpotifyPlaylists)
        .thenAnswer((_) async => Result.error(Exception('offline')));
    expect(await vm.loadChoices(), isNull);
  });

  test('changeMainPlaylist saves info, then id, then syncs', () async {
    when(settings.getMainPlaylistInfo)
        .thenAnswer((_) async => (name: 'Rock', coverUrl: null));

    final message = await vm.changeMainPlaylist(playlist('p2', 'Rock'));

    expect(message, 'Main playlist: Rock.');
    expect(vm.mainPlaylistId, 'p2');
    expect(vm.mainName, 'Rock');
    verifyInOrder([
      () => settings.setMainPlaylistInfo(name: 'Rock', coverUrl: null),
      () => settings.setMainPlaylistId('p2'),
      () => library.syncIfChanged(force: true),
    ]);
  });

  test('choosing the current main playlist does nothing', () async {
    expect(await vm.changeMainPlaylist(playlist('m1', 'Everything')), isNull);
    verifyNever(() => settings.setMainPlaylistId(any()));
  });

  test('logout delegates to the auth repository', () async {
    await vm.logout();
    verify(auth.logout).called(1);
  });
}