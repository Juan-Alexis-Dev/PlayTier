import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/about_repository.dart';
import 'package:playtier/domain/models/playback_state.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/track_about.dart';
import 'package:playtier/features/player/about_view_model.dart';

class MockAbout extends Mock implements AboutRepository {}

final track = PlaybackState(
  trackUri: 'spotify:track:t1',
  trackName: 'Song',
  artistNames: const ['Muse'],
  albumName: 'Album',
  duration: const Duration(minutes: 4),
  position: Duration.zero,
  isPlaying: true,
  updatedAt: DateTime(2026, 1, 1),
);

void main() {
  late MockAbout repo;

  setUpAll(() => registerFallbackValue(track));
  setUp(() => repo = MockAbout());

  test('load shows the info', () async {
    when(() => repo.get(any())).thenAnswer(
      (_) async => const Result.ok(TrackAbout(artistBio: 'A band.')),
    );
    final vm = AboutViewModel(repo, track);

    final future = vm.load();
    expect(vm.loading, isTrue);
    await future;

    expect(vm.loading, isFalse);
    expect(vm.about?.artistBio, 'A band.');
    expect(vm.error, isNull);
  });

  test('error shows a message and retry works', () async {
    when(() => repo.get(any()))
        .thenAnswer((_) async => Result.error(Exception('db')));
    final vm = AboutViewModel(repo, track);

    await vm.load();
    expect(vm.about, isNull);
    expect(vm.error, isNotNull);

    when(() => repo.get(any()))
        .thenAnswer((_) async => const Result.ok(TrackAbout.empty));
    await vm.load();
    expect(vm.error, isNull);
    expect(vm.about, isNotNull);
  });

  test('closing the sheet while loading does not throw', () async {
    when(() => repo.get(any()))
        .thenAnswer((_) async => const Result.ok(TrackAbout.empty));
    final vm = AboutViewModel(repo, track);

    final future = vm.load();
    vm.dispose();
    await future;
  });
}
