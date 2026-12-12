// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonBack => 'Back';

  @override
  String get commonNext => 'Next';

  @override
  String get commonSkip => 'Skip';

  @override
  String get commonClose => 'Close';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String trackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0';
  }

  @override
  String get moreOptions => 'More options';

  @override
  String get addMusic => 'Add music';

  @override
  String get addToQueue => 'Add to queue';

  @override
  String get likeLevel => 'Like level';

  @override
  String levelN(int level) {
    return 'Level $level';
  }

  @override
  String get notInMainNoLevel =>
      'Not in your main playlist, so it has no level.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get playlistOrder => 'Playlist order';

  @override
  String get playAction => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get previous => 'Previous';

  @override
  String get queue => 'Queue';

  @override
  String get nowPlaying => 'Now playing';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get navGenres => 'Genres';

  @override
  String get navArtists => 'Artists';

  @override
  String get navSettings => 'Settings';

  @override
  String get homeYourPlaylists => 'Your playlists';

  @override
  String get homeLiked => 'Liked';

  @override
  String homeLikedSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0 · levels 2–5';
  }

  @override
  String get homeEmptyPlaylists =>
      'Playlists you create with PlayTier will appear here.';

  @override
  String get playlistShowPlaying => 'Show playing track';

  @override
  String get playlistCheckChanges => 'Check for changes';

  @override
  String get playlistKindPlaylist => 'Playlist';

  @override
  String get playlistKindGenre => 'Genre';

  @override
  String get playlistKindArtist => 'Artist';

  @override
  String get playlistAddedToQueue => 'Added to queue.';

  @override
  String playlistRemovedFrom(String name) {
    return 'Removed from $name.';
  }

  @override
  String get playlistRemoveMainTitle => 'Remove from main playlist?';

  @override
  String playlistRemoveMainBody(String track) {
    return '\"$track\" will be removed from your main playlist in Spotify, from its genre and artist playlists, and its like level will be lost.';
  }

  @override
  String get playlistEmptyLevelsHidden =>
      'Every level is hidden. Turn one on above.';

  @override
  String get playlistEmptyNoMatch => 'No tracks match these filters.';

  @override
  String get playlistEmptyLiked =>
      'No liked tracks yet. Give a track 2 or more stars in Now Playing or from its options.';

  @override
  String get playlistEmptyVirtual =>
      'No tracks left here. They were removed from the main playlist.';

  @override
  String get playlistEmptyNoTracks =>
      'This playlist has no playable tracks yet.';

  @override
  String playlistHeaderSubtitle(int count, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0 · $duration';
  }

  @override
  String get shuffleNormal => 'Shuffle';

  @override
  String get shuffleByLevels => 'Shuffle by levels';

  @override
  String get shuffleNormalDescription => 'Shuffle: every song once';

  @override
  String get shuffleByLevelsDescription =>
      'Shuffle by levels: ★N plays N times';

  @override
  String get shuffleMode => 'Shuffle mode';

  @override
  String get sort => 'Sort';

  @override
  String get newSubplaylist => 'New subplaylist';

  @override
  String filtersShownOfTotal(int shown, int total) {
    return '$shown of $total tracks';
  }

  @override
  String filtersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters',
      one: '1 filter',
    );
    return '$_temp0';
  }

  @override
  String get createPlaylist => 'Create playlist';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortDateAdded => 'Date added';

  @override
  String get sortTitle => 'Title';

  @override
  String get sortArtist => 'Artist';

  @override
  String get sortAlbum => 'Album';

  @override
  String get sortDuration => 'Duration';

  @override
  String get removeFromPlaylist => 'Remove from playlist';

  @override
  String get nowPlayingNothing =>
      'Nothing is playing. Open Spotify on a device, or play a playlist from PlayTier.';

  @override
  String get openSpotify => 'Open Spotify';

  @override
  String get playingFrom => 'Playing from';

  @override
  String get openInSpotify => 'Open in Spotify';

  @override
  String get nowPlayingNotInMain =>
      'Not in your main playlist, so it has no level yet.';

  @override
  String get addToMain => 'Add to main playlist';

  @override
  String get addedToMainWaiting =>
      'Added to your main playlist. The stars turn on in a moment.';

  @override
  String get added => 'Added';

  @override
  String get lyrics => 'Lyrics';

  @override
  String get about => 'About';

  @override
  String get chooseDevice => 'Choose device';

  @override
  String get repeatOff => 'Repeat: off';

  @override
  String get repeatPlaylist => 'Repeat: playlist';

  @override
  String get repeatTrack => 'Repeat: track';

  @override
  String get queueNextInQueue => 'Next in queue';

  @override
  String get queueEmpty =>
      'Nothing here yet. Play or shuffle a list in PlayTier to see what comes next.';

  @override
  String get queueLost =>
      'Something PlayTier did not start is playing, so what comes next is unknown. The queue comes back when the list PlayTier started plays again.';

  @override
  String queueNextFrom(String name) {
    return 'Next from $name';
  }

  @override
  String get queueCannotJump =>
      'Started with Play: to start from another track, tap it in the playlist.';

  @override
  String get queueLastTrack => 'This is the last track of the list.';

  @override
  String onboardingStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get onboardingWelcome => 'Welcome to PlayTier';

  @override
  String get onboardingLoggedOut =>
      'You are logged out of Spotify (logged out or the session expired). Log in again to continue: your levels and playlists are still here.';

  @override
  String get onboardingLoginPrompt =>
      'Log in with your Spotify Premium account to start.';

  @override
  String get onboardingLogin => 'Log in with Spotify';

  @override
  String get onboardingFinishInBrowser => 'Finish the login in your browser…';

  @override
  String get onboardingChangeKeys => 'Change API keys';

  @override
  String onboardingContinueWithout(String name) {
    return 'Continue without $name?';
  }

  @override
  String get onboardingAddNow => 'Add it now';

  @override
  String onboardingApiIntro(int index, int count) {
    return 'API $index of $count: PlayTier uses your own keys, one screen per API. You can change them later in Settings → API keys.';
  }

  @override
  String get onboardingSaveAndContinue => 'Save and continue';

  @override
  String get onboardingMainTitle => 'Choose your main playlist';

  @override
  String get onboardingMainSubtitle =>
      'The Spotify playlist that holds all your music.';

  @override
  String get onboardingHomeTitle => 'What should Home show?';

  @override
  String get onboardingHomeSubtitle =>
      'Under \"Your playlists\". You can change it later in Settings.';

  @override
  String get onboardingHomeAppOnly => 'Only PlayTier playlists';

  @override
  String get onboardingHomeAppOnlySubtitle =>
      'Playlists you create with this app.';

  @override
  String get onboardingHomeAll => 'Also my Spotify playlists';

  @override
  String get onboardingHomeAllSubtitle => 'Your other Spotify playlists too.';

  @override
  String get onboardingPaletteTitle => 'Pick a color palette';

  @override
  String get onboardingPaletteSubtitle =>
      'The app changes color right away. You can change it later.';

  @override
  String get onboardingFinish => 'Finish';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System';
}
