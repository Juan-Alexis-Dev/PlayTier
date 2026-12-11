import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/services/local/file_dialogs.dart';
import 'package:playtier/data/services/local/file_service.dart';
import 'package:playtier/data/services/local/file_service_exception.dart';

/// Dialogs that return what the test sets and record what was saved.
class FakeDialogs implements FileDialogs {
  ChosenFile? picked;

  /// Where the save dialog "saves"; null = cancelled.
  String? savedAt;
  Exception? saveError;

  String? savedName;
  Uint8List? savedBytes;

  @override
  Future<ChosenFile?> pickJson({required String title}) async => picked;

  @override
  Future<ChosenFile?> pickImage({required String title}) async => picked;

  @override
  Future<String?> saveJson({
    required String title,
    required String fileName,
    required Uint8List bytes,
  }) async {
    if (saveError case final error?) throw error;
    savedName = fileName;
    savedBytes = bytes;
    return savedAt;
  }
}

/// A chosen file with [bytes]; [length] as the platform reports it.
ChosenFile chosen(List<int> bytes, {int? length, String name = 'a.json'}) {
  var reads = 0;
  return (
    name: name,
    length: length,
    readBytes: () async {
      reads++;
      if (reads > 1) fail('read twice');
      return Uint8List.fromList(bytes);
    },
  );
}

Matcher fileError(FileErrorKind kind) =>
    throwsA(isA<FileServiceException>().having((e) => e.kind, 'kind', kind));

void main() {
  late FakeDialogs dialogs;
  late FileService service;

  setUp(() {
    dialogs = FakeDialogs();
    service = FileService(dialogs);
  });

  group('pickJson', () {
    test('cancelled dialog returns null', () async {
      expect(await service.pickJson(), isNull);
    });

    test('returns the name and the UTF-8 text', () async {
      dialogs.picked = chosen(
        utf8.encode('{"name": "Morado ñ"}'),
        name: 'palette.json',
      );
      final file = await service.pickJson();
      expect(file?.name, 'palette.json');
      expect(file?.text, '{"name": "Morado ñ"}');
    });

    test('removes a UTF-8 byte order mark', () async {
      dialogs.picked = chosen([0xEF, 0xBB, 0xBF, ...utf8.encode('{}')]);
      expect((await service.pickJson())?.text, '{}');
    });

    test('a known size above maxBytes is refused without reading', () async {
      dialogs.picked = (
        name: 'big.json',
        length: FileService.maxBytes + 1,
        readBytes: () async => fail('must not read'),
      );
      await expectLater(service.pickJson(), fileError(FileErrorKind.tooLarge));
    });

    test('an unknown size is checked after reading', () async {
      dialogs.picked = chosen(Uint8List(FileService.maxBytes + 1));
      await expectLater(service.pickJson(), fileError(FileErrorKind.tooLarge));
    });

    test('binary content is notText', () async {
      dialogs.picked = chosen([0xFF, 0xFE, 0x00, 0xC3]);
      await expectLater(service.pickJson(), fileError(FileErrorKind.notText));
    });

    test('a read error is an io error', () async {
      dialogs.picked = (
        name: 'gone.json',
        length: null,
        readBytes: () async => throw const FileSystemException('gone'),
      );
      await expectLater(service.pickJson(), fileError(FileErrorKind.io));
    });
  });

  group('pickImage', () {
    test('cancelled dialog returns null', () async {
      expect(await service.pickImage(), isNull);
    });

    test('returns the name and the bytes as they are', () async {
      dialogs.picked = chosen([0xFF, 0xD8, 0xFF], name: 'cover.jpg');
      final file = await service.pickImage();
      expect(file?.name, 'cover.jpg');
      expect(file?.bytes, [0xFF, 0xD8, 0xFF]);
    });

    test(
      'a known size above maxImageBytes is refused without reading',
      () async {
        dialogs.picked = (
          name: 'big.png',
          length: FileService.maxImageBytes + 1,
          readBytes: () async => fail('should not read'),
        );
        await expectLater(
          service.pickImage(),
          fileError(FileErrorKind.tooLarge),
        );
      },
    );

    test('a read error becomes an io error', () async {
      dialogs.picked = (
        name: 'cover.png',
        length: null,
        readBytes: () async => throw const FileSystemException('denied'),
      );
      await expectLater(service.pickImage(), fileError(FileErrorKind.io));
    });
  });

  group('saveJson', () {
    test('adds .json to the suggested name', () async {
      await service.saveJson(fileName: 'playtier-levels', json: '{}');
      expect(dialogs.savedName, 'playtier-levels.json');
    });

    test('keeps a name that already ends in .json', () async {
      await service.saveJson(fileName: 'Palette.JSON', json: '{}');
      expect(dialogs.savedName, 'Palette.JSON');
    });

    test('sends the UTF-8 bytes and returns where it was saved', () async {
      dialogs.savedAt = '/home/me/out.json';

      final saved = await service.saveJson(
        fileName: 'out',
        json: '{"name": "Café"}',
      );

      expect(saved, '/home/me/out.json');
      expect(utf8.decode(dialogs.savedBytes!), '{"name": "Café"}');
    });

    test('cancelled dialog returns null', () async {
      expect(await service.saveJson(fileName: 'x', json: '{}'), isNull);
    });

    test('a dialog error is an io error', () async {
      dialogs.saveError = Exception('no zenity');
      await expectLater(
        service.saveJson(fileName: 'out', json: '{}'),
        fileError(FileErrorKind.io),
      );
    });
  });
}
