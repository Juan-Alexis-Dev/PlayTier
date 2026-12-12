import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playback_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../domain/engines/playlist_name_generator.dart';
import '../../domain/models/playlist_draft.dart';
import '../../domain/models/result.dart';
import '../../domain/models/track.dart';
import '../../shared/error_message.dart';
import '../../shared/playback_error_message.dart';
import '../../l10n/app_text.dart';
import '../../domain/models/smart_rule.dart';

/// What the preview finished with, so the screen can close and report it.
enum PreviewOutcome { played, saved }

/// State of the preview screen (FR-8): name, removable tracks and the two
/// ways to finish, Temporary (plays through the playback playlist) or
/// Permanent (creates a real playlist in Spotify).
class PreviewViewModel extends ChangeNotifier {
  PreviewViewModel({
    required PlaylistDraft draft,
    required this._library,
    required this._playback,
    required this._playlists,
  }) : _name = draft.name,
       _tracks = List.of(draft.tracks),
       _draftArtistNames = draft.artistNames,
       _rule = draft.rule;

  final LibraryRepository _library;
  final PlaybackRepository _playback;
  final PlaylistRepository _playlists;

  StreamSubscription<Map<String, String>>? _artistsSub;
  Map<String, String> _artistNames = const {};

  /// Names that came with the draft (Discover artists not in the library).
  final Map<String, String> _draftArtistNames;

  String _name;
  final List<Track> _tracks;
  final SmartRule? _rule;
  bool _autoUpdate = true;
  bool _busy = false;
  String? _errorMessage;
  PreviewOutcome? _outcome;

  String get name => _name;
  List<Track> get tracks => List.unmodifiable(_tracks);
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;

  /// Set once playback started or the playlist was saved.
  PreviewOutcome? get outcome => _outcome;

  PlaylistDraft get draft => PlaylistDraft(
    name: _name,
    tracks: List.unmodifiable(_tracks),
    artistNames: _draftArtistNames,
    rule: _rule,
  );

  /// The draft came from the main playlist's views and filters, so
  /// Permanent can add new matching songs later (FR-8.3).
  bool get canAutoUpdate => _rule != null;

  /// "Add new songs automatically", on by default (FR-8.3).
  bool get autoUpdate => _autoUpdate;

  void setAutoUpdate(bool value) {
    _autoUpdate = value;
    notifyListeners();
  }

  bool get canFinish => !_busy && _tracks.isNotEmpty;

  /// Saving needs a name; the generator's fallback is used if it is blank.
  String get nameToSave =>
      _name.trim().isEmpty ? PlaylistNameGenerator.fallback : _name.trim();

  /// Artist names of [track]: from the library, else from the draft.
  String artistsOf(Track track) => track.artistIds
      .map((id) => _artistNames[id] ?? _draftArtistNames[id])
      .whereType<String>()
      .join(', ');

  void init() {
    _artistsSub = _library.watchArtistNames().listen((names) {
      _artistNames = names;
      notifyListeners();
    });
  }

  void rename(String name) {
    _name = name;
    notifyListeners();
  }

  /// Removes the track at [index] and returns it (for "Undo").
  Track removeAt(int index) {
    final track = _tracks.removeAt(index);
    notifyListeners();
    return track;
  }

  /// Puts back a removed track at its old [index].
  void undoRemove(int index, Track track) {
    _tracks.insert(index.clamp(0, _tracks.length), track);
    notifyListeners();
  }

  /// Temporary: writes the list to the playback playlist and plays it.
  Future<void> playTemporary() => _finish(() async {
    final played = await _playback.playTracks(
      List.of(_tracks),
      name: nameToSave,
    );
    if (played case Error(:final error)) {
      return playbackErrorMessage(error);
    }
    _outcome = PreviewOutcome.played;
    return null;
  });

  /// Permanent: creates a real, private playlist in Spotify. The tracks
  /// are not added to the main playlist (FR-10.7).
  Future<void> savePermanent() => _finish(() async {
    final created = await _playlists.createPermanent(
      nameToSave,
      [for (final t in _tracks) t.uri],
      rule: _rule,
      autoUpdate: _autoUpdate,
    );
    if (created case Error(:final error)) {
      return describeError(
        error,
        fallback: AppText.current.previewCreateFailed,
      );
    }
    _outcome = PreviewOutcome.saved;
    return null;
  });

  /// Runs [action], which returns an error message or null on success.
  Future<void> _finish(Future<String?> Function() action) async {
    if (!canFinish) return;
    _busy = true;
    _errorMessage = null;
    notifyListeners();

    _errorMessage = await action();

    _busy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _artistsSub?.cancel();
    super.dispose();
  }
}
