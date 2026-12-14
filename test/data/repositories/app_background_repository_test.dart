import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/app_background_repository.dart';
import 'package:playtier/data/repositories/playback_cover_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/file_service.dart';
import 'package:playtier/domain/models/result.dart';

class MockFiles extends Mock implements FileService {}

/// The app background: an image from the device, kept in settings.
void main() {
  late AppDatabase db;
  late SettingsRepository settings;
  late MockFiles files;
  late AppBackgroundRepository repo;

  void pick(List<int>? bytes) =>
      when(() => files.pickImage(title: any(named: 'title'))).thenAnswer(
        (_) async => bytes == null
            ? null
            : (name: 'wall.png', bytes: Uint8List.fromList(bytes)),
      );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
    files = MockFiles();
    repo = AppBackgroundRepository(
      settings: settings,
      files: files,
      // [0, …] is not an image; otherwise the bytes themselves.
      encode: (bytes) async {
        if (bytes.first == 0) throw const FormatException('not an image');
        return base64Encode(bytes);
      },
    );
  });
  tearDown(() => db.close());

  test('none by default', () async {
    expect(await repo.load(), isNull);
  });

  test('a picked image is saved and loads again', () async {
    pick([7, 8, 9]);

    final result = await repo.pick();

    expect((result as Ok<Uint8List?>).value, [7, 8, 9]);
    expect(await repo.load(), [7, 8, 9]);
  });

  test('cancelled keeps the previous one', () async {
    pick([7]);
    await repo.pick();
    pick(null);

    expect((await repo.pick() as Ok<Uint8List?>).value, isNull);
    expect(await repo.load(), [7]);
  });

  test('not an image is refused', () async {
    pick([0]);

    final result = await repo.pick();

    expect(
      ((result as Error).error as CoverException).kind,
      CoverErrorKind.invalidImage,
    );
    expect(await repo.load(), isNull);
  });

  test('remove goes back to none', () async {
    pick([7]);
    await repo.pick();

    await repo.remove();

    expect(await repo.load(), isNull);
  });
}
