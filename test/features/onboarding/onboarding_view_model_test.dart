import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/api_key_exception.dart';
import 'package:playtier/data/repositories/api_keys_repository.dart';
import 'package:playtier/data/repositories/auth_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/domain/models/api_keys.dart';
import 'package:playtier/domain/models/api_kind.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/onboarding/onboarding_view_model.dart';
import 'package:playtier/features/settings/settings_view_model.dart';

class MockAuth extends Mock implements AuthRepository {}

class MockKeys extends Mock implements ApiKeysRepository {}

class MockPlaylists extends Mock implements PlaylistRepository {}

class MockSettings extends Mock implements SettingsViewModel {}

void main() {
  const clientId = '0123456789abcdef0123456789abcdef';

  late MockAuth auth;
  late MockKeys keys;
  late MockPlaylists playlists;
  late MockSettings settings;
  late ValueNotifier<bool> loggedIn;

  OnboardingViewModel create({
    bool isLoggedIn = false,
    bool onboardingDone = false,
    ApiKeys saved = const ApiKeys(),
  }) {
    loggedIn.value = isLoggedIn;
    when(() => settings.onboardingDone).thenReturn(onboardingDone);
    when(() => keys.current).thenReturn(saved);
    return OnboardingViewModel(
      auth: auth,
      keys: keys,
      playlists: playlists,
      settings: settings,
    )..init();
  }

  setUp(() {
    auth = MockAuth();
    keys = MockKeys();
    playlists = MockPlaylists();
    settings = MockSettings();
    loggedIn = ValueNotifier(false);
    when(() => auth.isLoggedIn).thenReturn(loggedIn);
    when(playlists.getOwnedSpotifyPlaylists)
        .thenAnswer((_) async => const Result.ok([]));
  });

  tearDown(() => loggedIn.dispose());

  group('first step', () {
    test('first launch starts with the Spotify key, even with a default',
        () {
      expect(create().step, OnboardingStep.spotifyApi);
      expect(
        create(saved: const ApiKeys(spotifyClientId: clientId)).step,
        OnboardingStep.spotifyApi,
      );
    });

    test('a returning user with a Client ID goes straight to login', () {
      final vm = create(
        onboardingDone: true,
        saved: const ApiKeys(spotifyClientId: clientId),
      );
      expect(vm.step, OnboardingStep.login);
    });

    test('a returning user without a Client ID is asked for it', () {
      expect(create(onboardingDone: true).step, OnboardingStep.spotifyApi);
    });

    test('an existing session skips keys and login', () {
      final vm = create(
        isLoggedIn: true,
        saved: const ApiKeys(spotifyClientId: clientId),
      );
      expect(vm.step, OnboardingStep.mainPlaylist);
    });
  });

  group('API steps', () {
    test('one screen per API, then login', () async {
      when(() => keys.saveSpotifyClientId(clientId))
          .thenAnswer((_) async => const Result.ok(null));
      when(() => keys.saveListenBrainzToken('lb'))
          .thenAnswer((_) async => const Result.ok(null));
      final vm = create();

      expect(vm.step.api, ApiKind.spotify);
      await vm.saveApiKey(clientId);
      expect(vm.step, OnboardingStep.listenBrainzApi);
      expect(vm.step.api, ApiKind.listenBrainz);
      await vm.saveApiKey('lb');
      expect(vm.step, OnboardingStep.login);
    });

    test('a refused key shows why and stays on the step', () async {
      when(() => keys.saveSpotifyClientId(any())).thenAnswer(
        (_) async => const Result.error(ApiKeyException('Not a Client ID')),
      );
      final vm = create();

      await vm.saveApiKey('nope');

      expect(vm.step, OnboardingStep.spotifyApi);
      expect(vm.errorMessage, 'Not a Client ID');
      expect(vm.busy, isFalse);
    });

    test('ListenBrainz can be skipped, Spotify cannot', () async {
      when(() => keys.saveSpotifyClientId(clientId))
          .thenAnswer((_) async => const Result.ok(null));
      final vm = create();

      vm.skipApiKey();
      expect(vm.step, OnboardingStep.spotifyApi);

      await vm.saveApiKey(clientId);
      vm.skipApiKey();
      expect(vm.step, OnboardingStep.login);
    });

    test('from login the keys can be changed again (logged out)', () {
      final vm = create(
        onboardingDone: true,
        saved: const ApiKeys(spotifyClientId: clientId),
      );

      vm.editApiKeys();

      expect(vm.step, OnboardingStep.spotifyApi);
    });

    test('the API steps have no Back/Next navigation', () {
      final vm = create();
      expect(vm.canGoBack, isFalse);
      expect(vm.canGoNext, isFalse);
    });
  });
}
