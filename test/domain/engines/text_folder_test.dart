import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/text_folder.dart';

void main() {
  test('lower case without accents', () {
    expect(TextFolder.fold('Sía'), 'sia');
    expect(TextFolder.fold('Rock en ESPAÑOL'), 'rock en espanol');
    expect(TextFolder.fold('Björk · Mötley Crüe'), 'bjork · motley crue');
  });

  test('contains ignores case, accents and spaces around the query', () {
    expect(TextFolder.contains('Sía', ' SIA '), isTrue);
    expect(TextFolder.contains('Café Tacvba', 'cafe'), isTrue);
    expect(TextFolder.contains('Muse', 'blur'), isFalse);
  });

  test('an empty query matches everything', () {
    expect(TextFolder.contains('Muse', ''), isTrue);
    expect(TextFolder.contains('Muse', '   '), isTrue);
  });
}
