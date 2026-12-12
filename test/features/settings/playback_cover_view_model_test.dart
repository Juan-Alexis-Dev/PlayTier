import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/playback_cover_repository.dart';
import 'package:playtier/data/services/local/file_service_exception.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/settings/playback_cover_view_model.dart';

class MockCover extends Mock implements PlaybackCoverRepository {}

void main() {
  late MockCover repo;

  setUp(() {
    repo = MockCover();
    when(repo.hasCustomCover).thenAnswer((_) async => false);
    when(repo.currentCoverBytes)
        .thenAnswer((_) async => Uint8List.fromList([1, 2, 3]));
  });

  test('load reads the preview and whether it is custom', () async {
    when(repo.hasCustomCover).thenAnswer((_) async => true);
    final vm = PlaybackCoverViewModel(repo);

    await vm.load();

    expect(vm.preview, [1, 2, 3]);
    expect(vm.isCustom, isTrue);
  });

  test('import: cancelled → no message; done → "Cover updated."', () async {
    final vm = PlaybackCoverViewModel(repo);

    when(repo.importCover).thenAnswer((_) async => const Result.ok(false));
    expect(await vm.import(), isNull);

    when(repo.importCover).thenAnswer((_) async => const Result.ok(true));
    expect(await vm.import(), 'Cover updated.');
    expect(vm.busy, isFalse);
  });

  test('useDefault returns a message', () async {
    when(repo.useDefault).thenAnswer((_) async => const Result.ok(null));
    final vm = PlaybackCoverViewModel(repo);

    expect(await vm.useDefault(), 'Default cover restored.');
  });

  test('error texts', () {
    expect(
      PlaybackCoverViewModel.errorText(
        const FileServiceException(FileErrorKind.tooLarge, 'Too large.'),
      ),
      // Shown in the app's language, from the kind (FR-20.2).
      'The file is too large.',
    );
    expect(
      PlaybackCoverViewModel.errorText(
        const CoverException(CoverErrorKind.invalidImage),
      ),
      'Choose a JPEG or PNG image.',
    );
    expect(
      PlaybackCoverViewModel.errorText(
        const CoverException(CoverErrorKind.missingPermission),
      ),
      contains('Log out and log in again'),
    );
    expect(
      PlaybackCoverViewModel.errorText(
        const CoverException(CoverErrorKind.uploadFailed),
      ),
      contains('next time you play'),
    );
  });
}
