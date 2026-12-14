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

  @override
  String errorRateLimited(String service) {
    return '$service is limiting requests right now. Wait a few minutes and try again.';
  }

  @override
  String get errorNetwork =>
      'Could not reach the server. Check your internet connection and try again.';

  @override
  String get errorSessionExpired =>
      'Your Spotify session expired. Log out and log in again in Settings.';

  @override
  String get errorListenBrainzToken =>
      'ListenBrainz rejected your token. Paste it again in Settings → API keys (listenbrainz.org → Settings → User token).';

  @override
  String get errorPlaybackFailed => 'Could not start playback.';

  @override
  String get errorNoDevice =>
      'No active Spotify device. Open Spotify and try again.';

  @override
  String get errorSpotifyAppUnavailable =>
      'Could not connect to the Spotify app. Open it and try again.';

  @override
  String get errorPremiumRequired =>
      'Spotify rejected the request. A Premium account is required.';

  @override
  String get errorPlaybackRejected =>
      'Spotify rejected the request. Make sure Spotify is open on that device and try again.';

  @override
  String likeLevelOfMax(int level, int max) {
    return 'Like level $level of $max';
  }

  @override
  String get paused => 'Paused';

  @override
  String get playtierLogo => 'PlayTier logo';

  @override
  String get apiSpotifyTitle => 'Spotify Client ID';

  @override
  String get apiSpotifyPurpose =>
      'PlayTier logs in and controls Spotify through your own Spotify developer app. It is free and you only set it up once. A Spotify Premium account is required.';

  @override
  String get apiSpotifyEffort =>
      'Extra setup: about 5 minutes in the Spotify Developer Dashboard, then log in from PlayTier.';

  @override
  String get apiSpotifyUrlLabel => 'Open the Spotify Developer Dashboard';

  @override
  String get apiSpotifyStep1 =>
      'Log in to the Dashboard with your Spotify account and tap \"Create app\". Any name and description work (e.g. \"PlayTier\").';

  @override
  String get apiSpotifyStep2 =>
      'In \"Which API/SDKs are you planning to use?\" check Web API and Android.';

  @override
  String get apiSpotifyStep3 =>
      'Add these three Redirect URIs, exactly as written:';

  @override
  String get apiSpotifyStep4 =>
      'Only if you use Android: in \"Android packages\" add the package name and the SHA-1 of the PlayTier release:';

  @override
  String get apiSpotifyStep5 =>
      'Save, open \"User Management\" and add the name and e-mail of your Spotify account (and of anyone else who will use your app, up to 5 people).';

  @override
  String get apiSpotifyStep6 =>
      'Copy the Client ID from \"Basic Information\" and paste it below. No Client Secret is needed.';

  @override
  String get apiCopyDesktop => 'Linux and Windows';

  @override
  String get apiCopyPackage => 'Package name';

  @override
  String get apiSpotifyFieldHint => '32 letters and numbers';

  @override
  String get apiListenBrainzTitle => 'ListenBrainz token';

  @override
  String get apiListenBrainzPurpose =>
      'Discover uses ListenBrainz to find new music from your artists and genres, music you could like and music outside your usual taste.';

  @override
  String get apiListenBrainzEffort =>
      'Only log in: create a free account (or log in) and copy your token. No other setup.';

  @override
  String get apiListenBrainzUrlLabel => 'Open ListenBrainz settings';

  @override
  String get apiListenBrainzStep1 =>
      'Log in to listenbrainz.org (it uses a free MusicBrainz account; create one if you have none).';

  @override
  String get apiListenBrainzStep2 =>
      'Open Settings and copy your \"User token\".';

  @override
  String get apiListenBrainzStep3 => 'Paste it below.';

  @override
  String get apiListenBrainzFieldHint => 'Paste your ListenBrainz user token';

  @override
  String get apiListenBrainzMissing =>
      'Without a token, Discover is not available (New music from your artists, from your genres, Music you could like, Music to try and your own artists and genres). Everything else works, and you can add it later in Settings → API keys.';

  @override
  String get apiKeySaveFailed => 'Could not save the key. Try again.';

  @override
  String get apiKeyInvalidClientId =>
      'This is not a Client ID: it has 32 letters and numbers (0–9, a–f). Copy it from your app in the Spotify Dashboard.';

  @override
  String get apiKeyTokenEmpty => 'Paste your ListenBrainz token first.';

  @override
  String get apiKeyTokenRejected =>
      'ListenBrainz did not accept this token. Copy it again from listenbrainz.org → Settings → User token.';

  @override
  String get apiKeyChangeAppTitle => 'Use another Spotify app?';

  @override
  String get apiKeyChangeAppBody =>
      'Your session belongs to the current Client ID, so you will be logged out and need to log in again. Your levels and playlists stay on this device.';

  @override
  String get apiKeySaveAndLogOut => 'Save and log out';

  @override
  String apiKeySaved(String title) {
    return '$title saved';
  }

  @override
  String apiKeyRemoved(String title, String service) {
    return '$title removed. $service features are off.';
  }

  @override
  String missingApiTitle(String feature, String title) {
    return '$feature needs a $title';
  }

  @override
  String get notNow => 'Not now';

  @override
  String missingApiAdd(String service) {
    return 'Add $service key';
  }

  @override
  String get apiKeyRequired => 'Required';

  @override
  String get apiKeyOptional => 'Optional';

  @override
  String get apiKeyRequiredNotSet => 'Required · not set';

  @override
  String apiKeyOptionalNotSet(String service) {
    return 'Optional · not set: $service features are off';
  }

  @override
  String get commonSave => 'Save';

  @override
  String get showToken => 'Show token';

  @override
  String get hideToken => 'Hide token';

  @override
  String copiedValue(String label) {
    return '$label copied';
  }

  @override
  String copyValue(String label) {
    return 'Copy $label';
  }

  @override
  String get settingsApiKeys => 'API keys';

  @override
  String get settingsLikeLevels => 'Like levels';

  @override
  String get settingsPlaybackCover => 'Playback cover';

  @override
  String get settingsPalette => 'Palette';

  @override
  String get settingsLyrics => 'Lyrics';

  @override
  String get settingsShowLyrics => 'Show lyrics';

  @override
  String get settingsShowLyricsSubtitle =>
      'Lyrics button in Now Playing (synced lyrics from LRCLIB).';

  @override
  String get aboutUseSpotify => 'Your playlists, track data and playback';

  @override
  String get aboutUseMusicBrainz => 'Genres, artist search and links';

  @override
  String get aboutUseListenBrainz => 'Discover: popular and similar music';

  @override
  String get aboutUseWikipedia => 'Artist biographies (CC BY-SA)';

  @override
  String get aboutUseLrcLib => 'Synced lyrics';

  @override
  String get aboutNotAffiliated =>
      'Not affiliated with or endorsed by Spotify.';

  @override
  String aboutApp(String name, String version) {
    return 'About $name $version';
  }

  @override
  String get aboutSourceCode => 'Source code';

  @override
  String aboutDataFrom(String source) {
    return 'Data from $source';
  }

  @override
  String get settingsLibrary => 'Library';

  @override
  String get settingsMainPlaylist => 'Main playlist';

  @override
  String get settingsNotSelected => 'Not selected';

  @override
  String get settingsShowSpotifyPlaylists =>
      'Show my other Spotify playlists in Home';

  @override
  String get settingsShowSpotifyPlaylistsSubtitle =>
      'Off: only playlists created with PlayTier';

  @override
  String get settingsSyncNow => 'Sync now';

  @override
  String settingsLastSync(String date) {
    return 'Last sync: $date';
  }

  @override
  String get settingsNever => 'never';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsLogOutSpotify => 'Log out of Spotify';

  @override
  String get settingsLogOutSubtitle =>
      'Levels and settings stay on this device';

  @override
  String get errorLoadPlaylists => 'Could not load your playlists.';

  @override
  String settingsUseAsMainTitle(String name) {
    return 'Use \"$name\" as main playlist?';
  }

  @override
  String get settingsUseAsMainBody =>
      'Tracks that are not in it leave PlayTier, and their like levels are deleted. Export your like levels first if you may come back.';

  @override
  String get settingsChange => 'Change';

  @override
  String get settingsLogOutTitle => 'Log out?';

  @override
  String get settingsLogOutBody =>
      'You will need to log in to Spotify again. Your levels, playlists and settings stay on this device.';

  @override
  String get settingsLogOut => 'Log out';

  @override
  String get levelsExport => 'Export like levels';

  @override
  String get levelsExportSubtitle =>
      'Levels 2–5 and permanent playlists, to copy to another device';

  @override
  String get levelsImport => 'Import like levels';

  @override
  String get levelsImportSubtitle => 'Replaces the levels on this device';

  @override
  String get levelsImportTitle => 'Import like levels?';

  @override
  String get levelsReplace => 'Replace levels';

  @override
  String get levelsFile => 'Levels file';

  @override
  String get commonOk => 'OK';

  @override
  String get paletteImport => 'Import palette';

  @override
  String get paletteImportSubtitle => 'From a JSON file';

  @override
  String get paletteImported => 'Imported';

  @override
  String get paletteBuiltIn => 'Built-in';

  @override
  String get commonExport => 'Export';

  @override
  String get commonDelete => 'Delete';

  @override
  String get paletteFile => 'Palette file';

  @override
  String get coverImport => 'Import cover';

  @override
  String get coverCustom => 'Your image (JPEG or PNG)';

  @override
  String get coverDefault => 'Default cover · JPEG or PNG, cropped to a square';

  @override
  String get coverUseDefault => 'Use default cover';

  @override
  String savedTo(String path) {
    return 'Saved to $path';
  }

  @override
  String levelsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return 'Levels imported: $_temp0.';
  }

  @override
  String levelsPlaylistsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists added.',
      one: '1 playlist added.',
    );
    return '$_temp0';
  }

  @override
  String levelsFileFrom(String date) {
    return 'File from $date.';
  }

  @override
  String levelsWillGetLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks will get their level.',
      one: '1 track will get its level.',
    );
    return '$_temp0';
  }

  @override
  String levelsSkippedTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks not in your main playlist (skipped).',
      one: '1 track not in your main playlist (skipped).',
    );
    return '$_temp0';
  }

  @override
  String get levelsOthersToOne => 'Every other track goes back to level 1.';

  @override
  String get levelsPlaylistsUnchecked =>
      'Permanent playlists could not be checked (no connection): only levels will be imported.';

  @override
  String levelsPlaylistsToAdd(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permanent playlists will be added: $names.',
      one: '1 permanent playlist will be added: $names.',
    );
    return '$_temp0';
  }

  @override
  String levelsPlaylistsKnown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permanent playlists already in PlayTier.',
      one: '1 permanent playlist already in PlayTier.',
    );
    return '$_temp0';
  }

  @override
  String levelsPlaylistsMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count permanent playlists no longer in Spotify (skipped).',
      one: '1 permanent playlist no longer in Spotify (skipped).',
    );
    return '$_temp0';
  }

  @override
  String get levelsError => 'Something went wrong with the like levels.';

  @override
  String get syncAlready => 'Already syncing.';

  @override
  String get syncMainDone => 'Main playlist synced.';

  @override
  String syncMainChanged(String name) {
    return 'Main playlist: $name.';
  }

  @override
  String get errorSync => 'Could not sync with Spotify.';

  @override
  String get coverUpdated => 'Cover updated.';

  @override
  String get coverRestored => 'Default cover restored.';

  @override
  String get coverInvalid => 'Choose a JPEG or PNG image.';

  @override
  String get coverNeedsLogin =>
      'Saved. Log out and log in again to let PlayTier change the cover in Spotify.';

  @override
  String get coverUploadLater =>
      'Saved. It will be uploaded the next time you play something.';

  @override
  String paletteImportedMessage(String name) {
    return 'Palette \"$name\" imported.';
  }

  @override
  String get paletteDeleteFailed => 'Could not delete the palette.';

  @override
  String get paletteImportFailed => 'Could not import the palette.';

  @override
  String get paletteExportFailed => 'Could not export the palette.';

  @override
  String get fileTooLarge => 'The file is too large.';

  @override
  String get fileNotText => 'The file is not a text file.';

  @override
  String get fileIoError => 'Could not read or save the file.';

  @override
  String get paletteExport => 'Export palette';

  @override
  String get paletteNotJson => 'The file is not valid JSON.';

  @override
  String paletteBuiltInName(String name) {
    return '\"$name\" is a built-in palette. Rename it in the file.';
  }

  @override
  String get coverChooseImage => 'Choose a cover image';

  @override
  String get filtersTitle => 'Filters';

  @override
  String get commonClear => 'Clear';

  @override
  String get filtersAlbums => 'Albums';

  @override
  String filtersNoMatchQuery(String query) {
    return 'No genre, artist or album matches \"$query\".';
  }

  @override
  String get filtersReleaseYear => 'Release year';

  @override
  String get filtersNoTracks => 'No tracks match';

  @override
  String filtersShowTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count tracks',
      one: 'Show 1 track',
    );
    return '$_temp0';
  }

  @override
  String get filtersSearchHint => 'Search genres, artists, albums';

  @override
  String get filtersClearSearch => 'Clear search';

  @override
  String get filtersShowLess => 'Show less';

  @override
  String filtersShowAll(int count) {
    return 'Show all ($count)';
  }

  @override
  String get filtersAnyYear => 'Any year';

  @override
  String get filtersAnyTime => 'Any time';

  @override
  String get filtersClearDateAdded => 'Clear date added';

  @override
  String previewPlaying(String name) {
    return 'Playing \"$name\" in Spotify.';
  }

  @override
  String previewSaved(String name) {
    return 'Saved \"$name\" to your Spotify.';
  }

  @override
  String removedTrack(String name) {
    return 'Removed \"$name\".';
  }

  @override
  String get undo => 'Undo';

  @override
  String get previewTitle => 'New playlist';

  @override
  String get previewName => 'Name';

  @override
  String get previewNoTracks => 'No tracks left.';

  @override
  String get previewTemporary => 'Temporary';

  @override
  String get previewPermanent => 'Permanent';

  @override
  String get previewCreateFailed => 'Could not create the playlist in Spotify.';

  @override
  String get browseSearchGenres => 'Search genres';

  @override
  String get browseSearchArtists => 'Search artists';

  @override
  String get browseNoGenres =>
      'No genres yet. They appear after syncing your main playlist from Home.';

  @override
  String get browseNoArtists =>
      'No artists yet. They appear after syncing your main playlist from Home.';

  @override
  String browseNoGenresMatch(String query) {
    return 'No genres match \"$query\".';
  }

  @override
  String browseNoArtistsMatch(String query) {
    return 'No artists match \"$query\".';
  }

  @override
  String get browseLoadFailed => 'Could not load this page.';

  @override
  String get lyricsBack => 'Back to the song';

  @override
  String get lyricsNothingPlaying =>
      'Nothing is playing. Play a track to see its lyrics.';

  @override
  String get lyricsNone => 'No lyrics available';

  @override
  String get lyricsFromLrcLib => 'Lyrics from LRCLIB';

  @override
  String get lyricsLoadFailed => 'Could not load the lyrics.';

  @override
  String get aboutTheTrack => 'About the track';

  @override
  String aboutTheArtist(String name) {
    return 'About $name';
  }

  @override
  String get aboutArtistFallback => 'the artist';

  @override
  String get aboutNoDescription =>
      'No description found for this track or artist.';

  @override
  String get readMoreWikipedia => 'Read more on Wikipedia';

  @override
  String get moreOnMusicBrainz => 'More on MusicBrainz';

  @override
  String get readMore => 'Read more';

  @override
  String get aboutDetails => 'Details';

  @override
  String get aboutReleased => 'Released';

  @override
  String get aboutLoadFailed => 'Could not load the track info.';

  @override
  String get devicePlayOn => 'Play on';

  @override
  String get deviceNone =>
      'No devices found. Open Spotify on the device you want to use and refresh.';

  @override
  String get devicePlayingNow => 'Playing now';

  @override
  String get errorSaveLevel => 'Could not save the level.';

  @override
  String get errorAddToMain => 'Could not add the track to the main playlist.';

  @override
  String showingSavedData(String reason) {
    return '$reason Showing saved data.';
  }

  @override
  String get errorRemoveTrack => 'Could not remove the track.';

  @override
  String get errorLoadPlaylist => 'Could not load this playlist from Spotify.';

  @override
  String get onboardingLoginFailed => 'Login failed. Please try again.';

  @override
  String get onboardingSaveFailed => 'Could not save your choices.';

  @override
  String get discoverFromArtistsTitle => 'New music from your artists';

  @override
  String get discoverFromArtistsDescription =>
      'Popular tracks of your artists that you don\'t have yet.';

  @override
  String get discoverFromGenresTitle => 'New music from your genres';

  @override
  String get discoverFromGenresDescription =>
      'Tracks from the genres you listen to the most.';

  @override
  String get discoverYouCouldLikeTitle => 'Music you could like';

  @override
  String get discoverYouCouldLikeDescription =>
      'Similar artists and tracks, inside your taste.';

  @override
  String get discoverToTryTitle => 'Music to try';

  @override
  String get discoverToTryDescription =>
      'Popular music outside your usual genres.';

  @override
  String get discoverCustomTitle => 'Own parameters';

  @override
  String get discoverCustomDescription =>
      'Pick artists or genres to discover from.';

  @override
  String get discoverComingSoon => 'Coming soon';

  @override
  String get discoverFeature => 'Discover';

  @override
  String get discoverButton => 'Discover';

  @override
  String get discoverWantNew => 'Want new music? Try these:';

  @override
  String get discoverNeedsToken => 'Discover needs a free ListenBrainz token.';

  @override
  String get discoverWorksWithout =>
      'Search and every other feature work without it.';

  @override
  String get commonAdd => 'Add';

  @override
  String get discoverError =>
      'Could not get suggestions. Check your connection and try again.';

  @override
  String get discoverEmpty => 'No new tracks found. Try another option.';

  @override
  String get discoverAnyParameter => 'Add any artist or genre';

  @override
  String get paramArtist => 'Artist';

  @override
  String get paramGenre => 'Genre';

  @override
  String get searchDiscoverTitle => 'Search & Discover';

  @override
  String get searchHint => 'Search tracks, artists or albums';

  @override
  String get searchInThisPlaylist => 'In this playlist';

  @override
  String get searchInMainPlaylist => 'In main playlist';

  @override
  String get searchAddToThis => 'Add to this playlist';

  @override
  String get searchAddToMain => 'Add to main playlist';

  @override
  String get searchLoadMore => 'Load more';

  @override
  String get searchHintTarget =>
      'Search Spotify for tracks to add to this playlist.';

  @override
  String get searchHintMain => 'Search Spotify by track, artist or album.';

  @override
  String get searchFailed =>
      'Search failed. Check your connection and try again.';

  @override
  String get searchAddToPlaylistFailed =>
      'Could not add the track to this playlist. Try again.';

  @override
  String get searchAddedNotMain =>
      'Added to this playlist, but not to the main playlist.';

  @override
  String get searchAddFailed => 'Could not add the track. Try again.';

  @override
  String discoverWait(int seconds) {
    return 'Try again in $seconds s';
  }

  @override
  String discoverButtonWait(int seconds) {
    return 'Discover ($seconds s)';
  }

  @override
  String discoverUpTo(int count) {
    return 'Up to $count artists or genres';
  }

  @override
  String removeItem(String name) {
    return 'Remove $name';
  }

  @override
  String addToTarget(String name) {
    return 'Add to $name';
  }

  @override
  String searchTypeMore(int count) {
    return 'Type at least $count characters.';
  }

  @override
  String searchNoResults(String query) {
    return 'No results for \"$query\".';
  }

  @override
  String searchAddedToMain(String name) {
    return 'Added \"$name\" to your main playlist.';
  }

  @override
  String searchAddedTo(String name, String playlist) {
    return 'Added \"$name\" to \"$playlist\".';
  }

  @override
  String get settingsThemeMode => 'Mode';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get loading => 'Loading';

  @override
  String get homeContinue => 'Continue';

  @override
  String homeFrom(String name) {
    return 'From $name';
  }

  @override
  String get homeSummaryTitle => 'Your main playlist';

  @override
  String get homeTopGenres => 'Top genres';

  @override
  String get homeTopArtists => 'Top artists';

  @override
  String get previewAutoUpdate => 'Add new songs automatically';

  @override
  String get previewAutoUpdateSubtitle =>
      'When saved as Permanent: songs you add to your main playlist that match it join this playlist.';

  @override
  String smartAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs added to $name',
      one: '1 song added to $name',
    );
    return '$_temp0';
  }

  @override
  String get likedSongs => 'Liked Songs';

  @override
  String get errorLikedSongsAccess =>
      'PlayTier cannot read your Liked Songs yet. Log out and log in again in Settings to allow it.';

  @override
  String get likedSongsSubtitle => 'Your saved songs in Spotify';

  @override
  String get shuffleSmart => 'Smart shuffle by levels';

  @override
  String get shuffleSmartDescription =>
      'Smart shuffle by levels: ★N plays N times, with 1 song like this list every 4';

  @override
  String get smartShuffleFeature => 'Smart shuffle';

  @override
  String get suggestion => 'Suggestion';

  @override
  String get suggestionNotInMain =>
      'Suggested by Discover: it is not in your main playlist.';

  @override
  String get notInterested => 'Not interested';

  @override
  String smartShuffleWait(int seconds) {
    return 'New suggestions in $seconds s: this round has none.';
  }

  @override
  String get smartShuffleNone =>
      'No suggestions found for this list: the round is by levels.';

  @override
  String get smartShuffleFailed =>
      'Could not get suggestions: the round is by levels.';

  @override
  String get widgetNothingPlaying => 'Nothing playing';

  @override
  String get widgetNotInMain => 'Not in your main playlist';

  @override
  String get notificationChannelName => 'Song and level';

  @override
  String get notificationLowerLevel => 'Lower level';

  @override
  String get notificationRaiseLevel => 'Raise level';

  @override
  String get notificationOpenApp => 'Open PlayTier';

  @override
  String get settingsNotification => 'Notification';

  @override
  String get settingsLevelNotification => 'Notification with the level';

  @override
  String get settingsLevelNotificationSubtitle =>
      'The song playing, its artists and its level, with buttons to raise or lower it. Also on the lock screen.';

  @override
  String get levelNotificationDenied =>
      'Android did not allow notifications. Turn them on in the app settings.';

  @override
  String get shuffleSmartSimple => 'Smart shuffle';

  @override
  String get shuffleSmartSimpleDescription =>
      'Smart shuffle: every song once, with 1 song like this list every 4';

  @override
  String get playlistChangeCover => 'Change cover';

  @override
  String get playlistChangeCoverSubtitle =>
      'An image from your device, cropped to a square. It also changes in Spotify.';

  @override
  String get playlistCoverNeedsLogin =>
      'Spotify did not allow it. Log out and log in again to let PlayTier change covers.';

  @override
  String get playlistCoverFailed =>
      'The cover could not be changed. Try again.';

  @override
  String get appBackground => 'App background';

  @override
  String get appBackgroundSubtitle =>
      'An image from your device behind the screens, softened so text stays readable.';

  @override
  String get appBackgroundRemove => 'Remove background';

  @override
  String get appBackgroundChooseImage => 'Choose a background image';

  @override
  String get appBackgroundUpdated => 'Background updated.';

  @override
  String get appBackgroundFailed => 'The background could not be saved.';

  @override
  String get smartShuffleSearching => 'Finding suggestions…';

  @override
  String get discoverSearching => 'Searching… this takes a few seconds.';

  @override
  String get likedChangeCoverSubtitle =>
      'An image from your device, cropped to a square. Only in PlayTier: Liked is not a Spotify playlist.';

  @override
  String updateAvailable(String version) {
    return 'PlayTier $version is available';
  }

  @override
  String updateInstalled(String version) {
    return 'You have $version. Tap to open the release and download it.';
  }

  @override
  String get updateCheck => 'Check for updates';

  @override
  String get updateCheckSubtitle =>
      'Once a day, looks at the latest release on GitHub.';
}
