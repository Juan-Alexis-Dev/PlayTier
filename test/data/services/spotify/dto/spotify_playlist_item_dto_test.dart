import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_item_dto.dart';

Map<String, dynamic> track({List<Object?>? images}) => {
  'type': 'track',
  'id': 't1',
  'uri': 'spotify:track:t1',
  'name': 'Uprising',
  'duration_ms': 300000,
  'album': {'id': 'al1', 'name': 'The Resistance', 'images': ?images},
  'artists': [
    {'id': 'a1', 'name': 'Muse'},
  ],
};

void main() {
  test('takes the 300 px cover, not the largest (NFR-11)', () {
    final dto = SpotifyPlaylistItemDto.tryParseTrack(
      track(
        images: [
          {'url': 'https://img/640', 'width': 640, 'height': 640},
          {'url': 'https://img/300', 'width': 300, 'height': 300},
          {'url': 'https://img/64', 'width': 64, 'height': 64},
        ],
      ),
    );

    expect(dto?.coverUrl, 'https://img/300');
  });

  test('images without size: the first one', () {
    final dto = SpotifyPlaylistItemDto.tryParseTrack(
      track(
        images: [
          {'url': 'https://img/a'},
          {'url': 'https://img/b'},
        ],
      ),
    );

    expect(dto?.coverUrl, 'https://img/a');
  });

  test('no images, missing array or broken entries: no cover', () {
    expect(
      SpotifyPlaylistItemDto.tryParseTrack(track(images: []))?.coverUrl,
      isNull,
    );
    expect(SpotifyPlaylistItemDto.tryParseTrack(track())?.coverUrl, isNull);
    expect(
      SpotifyPlaylistItemDto.tryParseTrack(
        track(
          images: [
            null,
            'x',
            {'width': 300},
          ],
        ),
      )?.coverUrl,
      isNull,
    );
  });
}
