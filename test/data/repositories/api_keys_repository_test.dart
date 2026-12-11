import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/api_key_exception.dart';
import 'package:playtier/data/repositories/api_keys_repository.dart';
import 'package:playtier/data/services/listenbrainz/listenbrainz_service.dart';
import 'package:playtier/data/services/local/secure_storage_service.dart';
import 'package:playtier/domain/models/api_keys.dart';
import 'package:playtier/domain/models/result.dart';

class MockStorage extends Mock implements SecureStorageService {}

class MockListenBrainz extends Mock implements ListenBrainzService {}

void main() {
  const clientId = '0123456789abcdef0123456789ABCDEF';
  const spotifyKey = ApiKeysRepository.spotifyStorageKey;
  const tokenKey = ApiKeysRepository.listenBrainzStorageKey;

  late MockStorage storage;
  late MockListenBrainz listenBrainz;

  ApiKeysRepository repo({String spotify = '', String token = ''}) =>
      ApiKeysRepository(
        storage: storage,
        listenBrainz: listenBrainz,
        defaultSpotifyClientId: spotify,
        defaultListenBrainzToken: token,
      );

  setUp(() {
    storage = MockStorage();
    listenBrainz = MockListenBrainz();
    when(() => storage.read(any())).thenAnswer((_) async => null);
    when(() => storage.write(any(), any())).thenAnswer((_) async {});
  });

  group('load', () {
    test('without saved keys uses the compiled defaults', () async {
      final keys = repo(spotify: clientId, token: 'lb-default');
      await keys.load();

      expect(
        keys.current,
        const ApiKeys(
          spotifyClientId: clientId,
          listenBrainzToken: 'lb-default',
        ),
      );
    });

    test('saved keys win over the defaults', () async {
      when(() => storage.read(spotifyKey)).thenAnswer((_) async => 'saved');
      when(() => storage.read(tokenKey)).thenAnswer((_) async => 'lb-saved');
      final keys = repo(spotify: clientId, token: 'lb-default');
      await keys.load();

      expect(keys.current.spotifyClientId, 'saved');
      expect(keys.current.listenBrainzToken, 'lb-saved');
    });

    test('a removed token (saved as empty) keeps the default away', () async {
      when(() => storage.read(tokenKey)).thenAnswer((_) async => '');
      final keys = repo(token: 'lb-default');
      await keys.load();

      expect(keys.current.hasListenBrainzToken, isFalse);
    });

    test('unreadable storage falls back to the defaults', () async {
      when(() => storage.read(any())).thenThrow(Exception('no keyring'));
      final keys = repo(spotify: clientId);
      await keys.load();

      expect(keys.current.spotifyClientId, clientId);
    });
  });

  group('Spotify Client ID', () {
    test('a valid id is trimmed, saved and notified', () async {
      final keys = repo();
      var notified = 0;
      keys.keys.addListener(() => notified++);

      final result = await keys.saveSpotifyClientId('  $clientId \n');

      expect(result, isA<Ok<void>>());
      verify(() => storage.write(spotifyKey, clientId)).called(1);
      expect(keys.current.spotifyClientId, clientId);
      expect(notified, 1);
    });

    test('anything that is not 32 hex characters is refused', () async {
      final keys = repo();
      for (final bad in ['', 'abc', '${clientId}0', 'g' * 32]) {
        final result = await keys.saveSpotifyClientId(bad);
        expect(
          result,
          isA<Error<void>>().having(
            (e) => e.error,
            'error',
            isA<ApiKeyException>(),
          ),
          reason: bad,
        );
      }
      verifyNever(() => storage.write(any(), any()));
    });
  });

  group('ListenBrainz token', () {
    test('a token ListenBrainz accepts is saved', () async {
      when(() => listenBrainz.validateToken('lb-ok'))
          .thenAnswer((_) async => true);
      final keys = repo();

      final result = await keys.saveListenBrainzToken(' lb-ok ');

      expect(result, isA<Ok<void>>());
      verify(() => storage.write(tokenKey, 'lb-ok')).called(1);
      expect(keys.current.listenBrainzToken, 'lb-ok');
    });

    test('a rejected token is not saved', () async {
      when(() => listenBrainz.validateToken(any()))
          .thenAnswer((_) async => false);
      final keys = repo();

      final result = await keys.saveListenBrainzToken('lb-bad');

      expect(result, isA<Error<void>>());
      verifyNever(() => storage.write(any(), any()));
      expect(keys.current.hasListenBrainzToken, isFalse);
    });

    test('a network error is returned, nothing saved', () async {
      when(() => listenBrainz.validateToken(any()))
          .thenThrow(Exception('offline'));
      final keys = repo();

      final result = await keys.saveListenBrainzToken('lb-ok');

      expect(
        result,
        isA<Error<void>>().having((e) => e.error, 'error', isA<Exception>()),
      );
      verifyNever(() => storage.write(any(), any()));
    });

    test('an empty token is refused without asking ListenBrainz', () async {
      final keys = repo();

      final result = await keys.saveListenBrainzToken('   ');

      expect(result, isA<Error<void>>());
      verifyNever(() => listenBrainz.validateToken(any()));
    });

    test('remove saves an empty token', () async {
      final keys = repo(token: 'lb-default');
      await keys.load();

      await keys.removeListenBrainzToken();

      verify(() => storage.write(tokenKey, '')).called(1);
      expect(keys.current.hasListenBrainzToken, isFalse);
    });
  });
}
