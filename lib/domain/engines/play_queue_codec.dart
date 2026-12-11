import 'dart:convert';

import '../models/play_queue.dart';
import '../models/queue_item.dart';

/// Saves the play queue as JSON, so it survives closing the app (FR-18.2).
/// Pure Dart, no I/O.
///
/// [encode] saves the round ([PlayQueue.items], context and name). The
/// position and the "Add to queue" tracks ([encodeQueued]) are saved
/// apart: they change often and are small.
abstract final class PlayQueueCodec {
  static const version = 1;

  static String encode(PlayQueue queue) => jsonEncode({
    'version': version,
    'contextUri': ?queue.contextUri,
    'name': ?queue.name,
    'canJump': queue.canJump,
    'items': [for (final item in queue.items) _itemJson(item)],
  });

  /// The "Add to queue" tracks ([PlayQueue.queued]).
  static String encodeQueued(List<QueueItem> queued) => jsonEncode({
    'version': version,
    'items': [for (final item in queued) _itemJson(item)],
  });

  /// The saved "Add to queue" tracks; empty when [text] is not valid.
  static List<QueueItem> decodeQueued(String text) {
    try {
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic> || json['version'] != version) {
        return const [];
      }
      final items = json['items'];
      if (items is! List) return const [];
      return [
        for (final item in items)
          if (_item(item) case final parsed?) parsed,
      ];
    } on FormatException {
      return const [];
    }
  }

  static Map<String, Object> _itemJson(QueueItem item) => {
    'id': item.id,
    'uri': item.uri,
    'name': item.name,
    'artists': item.artists,
    'durationMs': item.duration.inMilliseconds,
    'coverUrl': ?item.coverUrl,
  };

  /// The saved queue at position 0, or null when [text] is not a queue
  /// of this [version] (then the app starts with an empty queue).
  static PlayQueue? decode(String text) {
    try {
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic> || json['version'] != version) {
        return null;
      }
      final items = json['items'];
      if (items is! List) return null;
      return PlayQueue(
        contextUri: _string(json['contextUri']),
        name: _string(json['name']),
        canJump: json['canJump'] != false,
        items: [
          for (final item in items)
            if (_item(item) case final parsed?) parsed,
        ],
      );
    } on FormatException {
      return null;
    }
  }

  /// One item, or null when a required field is missing.
  static QueueItem? _item(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final uri = json['uri'];
    final name = json['name'];
    if (id is! String || uri is! String || name is! String) return null;
    return QueueItem(
      id: id,
      uri: uri,
      name: name,
      artists: _string(json['artists']) ?? '',
      duration: Duration(
        milliseconds: switch (json['durationMs']) {
          final int ms => ms,
          _ => 0,
        },
      ),
      coverUrl: _string(json['coverUrl']),
    );
  }

  static String? _string(Object? value) => value is String ? value : null;
}
