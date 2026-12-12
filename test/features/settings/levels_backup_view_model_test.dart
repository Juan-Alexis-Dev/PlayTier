import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/levels_backup_repository.dart';
import 'package:playtier/data/repositories/levels_file_exception.dart';
import 'package:playtier/data/services/local/file_service_exception.dart';
import 'package:playtier/domain/models/levels_backup.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/settings/levels_backup_view_model.dart';

class MockRepo extends Mock implements LevelsBackupRepository {}

LevelsImportPreview preview({
  int tracksWithLevel = 120,
  int skippedTracks = 0,
  List<BackupPlaylist> playlistsToAdd = const [],
  int playlistsAlreadyKnown = 0,
  int playlistsMissing = 0,
  bool playlistsChecked = true,
  DateTime? exportedAt,
}) => (
  backup: LevelsBackup(exportedAt: exportedAt),
  tracksWithLevel: tracksWithLevel,
  skippedTracks: skippedTracks,
  playlistsToAdd: playlistsToAdd,
  playlistsAlreadyKnown: playlistsAlreadyKnown,
  playlistsMissing: playlistsMissing,
  playlistsChecked: playlistsChecked,
);

void main() {
  late MockRepo repo;
  late LevelsBackupViewModel vm;

  setUpAll(() => registerFallbackValue(preview()));

  setUp(() {
    repo = MockRepo();
    vm = LevelsBackupViewModel(repo);
  });
  tearDown(() => vm.dispose());

  group('export', () {
    test('reports where it was saved', () async {
      when(() => repo.exportToFile())
          .thenAnswer((_) async => const Result.ok('/home/me/l.json'));
      expect(await vm.export(), (
        failed: false,
        message: 'Saved to /home/me/l.json',
      ));
    });

    test('cancelled is null', () async {
      when(() => repo.exportToFile())
          .thenAnswer((_) async => const Result.ok(null));
      expect(await vm.export(), isNull);
    });

    test('file errors show their message', () async {
      when(() => repo.exportToFile()).thenAnswer(
        (_) async => const Result.error(
          FileServiceException(FileErrorKind.io, 'Could not save.'),
        ),
      );
      expect(await vm.export(), (
        failed: true,
        message: 'Could not read or save the file.',
      ));
    });

    test('busy while the dialog is open; a second tap does nothing', () async {
      final answer = Completer<Result<String?>>();
      when(() => repo.exportToFile()).thenAnswer((_) => answer.future);

      final first = vm.export();
      expect(vm.busy, isTrue);
      expect(await vm.export(), isNull);

      answer.complete(const Result.ok(null));
      await first;
      expect(vm.busy, isFalse);
      verify(() => repo.exportToFile()).called(1);
    });
  });

  group('pickImport', () {
    test('returns the preview', () async {
      final p = preview();
      when(() => repo.pickImport()).thenAnswer((_) async => Result.ok(p));
      final picked = await vm.pickImport();
      expect(picked?.preview, p);
      expect(picked?.outcome, isNull);
    });

    test('cancelled is null', () async {
      when(() => repo.pickImport())
          .thenAnswer((_) async => const Result.ok(null));
      expect(await vm.pickImport(), isNull);
    });

    test('an invalid file lists every error', () async {
      when(() => repo.pickImport()).thenAnswer(
        (_) async => const Result.error(
          LevelsFileException(['"version" is required.', 'Bad levels.']),
        ),
      );
      final picked = await vm.pickImport();
      expect(picked?.preview, isNull);
      expect(picked?.outcome, (
        failed: true,
        message: '"version" is required.\nBad levels.',
      ));
    });
  });

  group('apply', () {
    test('success message with tracks and playlists', () async {
      when(() => repo.applyImport(any()))
          .thenAnswer((_) async => const Result.ok(120));
      final outcome = await vm.apply(
        preview(
          playlistsToAdd: const [(id: 'p1', name: 'A'), (id: 'p2', name: 'B')],
        ),
      );
      expect(outcome, (
        failed: false,
        message: 'Levels imported: 120 tracks. 2 playlists added.',
      ));
    });

    test('singular and no playlists', () async {
      when(() => repo.applyImport(any()))
          .thenAnswer((_) async => const Result.ok(1));
      expect((await vm.apply(preview())).message, 'Levels imported: 1 track.');
    });

    test('errors are failed outcomes', () async {
      when(() => repo.applyImport(any()))
          .thenAnswer((_) async => Result.error(Exception('db')));
      expect((await vm.apply(preview())).failed, isTrue);
      expect(vm.busy, isFalse);
    });
  });

  group('summaryLines', () {
    test('full summary', () {
      final lines = LevelsBackupViewModel.summaryLines(
        preview(
          exportedAt: DateTime(2026, 11, 30, 12),
          skippedTracks: 3,
          playlistsToAdd: const [(id: 'p1', name: 'Rock + Pop')],
          playlistsAlreadyKnown: 2,
          playlistsMissing: 1,
        ),
      );
      expect(lines, [
        'File from 2026-11-30.',
        '120 tracks will get their level.',
        '3 tracks not in your main playlist (skipped).',
        'Every other track goes back to level 1.',
        '1 permanent playlist will be added: Rock + Pop.',
        '2 permanent playlists already in PlayTier.',
        '1 permanent playlist no longer in Spotify (skipped).',
      ]);
    });

    test('minimal summary leaves out empty lines', () {
      expect(LevelsBackupViewModel.summaryLines(preview(tracksWithLevel: 1)), [
        '1 track will get its level.',
        'Every other track goes back to level 1.',
      ]);
    });

    test('offline: playlists could not be checked', () {
      final lines = LevelsBackupViewModel.summaryLines(
        preview(playlistsChecked: false, playlistsMissing: 0),
      );
      expect(lines.last, contains('could not be checked'));
    });
  });
}
