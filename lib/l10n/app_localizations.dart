// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get commonNext;

  /// No description provided for @commonSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get commonSkip;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// Number of tracks, e.g. under a playlist name.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 track} other{{count} tracks}}'**
  String trackCount(int count);

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @addMusic.
  ///
  /// In en, this message translates to:
  /// **'Add music'**
  String get addMusic;

  /// No description provided for @addToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get addToQueue;

  /// No description provided for @likeLevel.
  ///
  /// In en, this message translates to:
  /// **'Like level'**
  String get likeLevel;

  /// Tooltip of a like level (1–5).
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String levelN(int level);

  /// No description provided for @notInMainNoLevel.
  ///
  /// In en, this message translates to:
  /// **'Not in your main playlist, so it has no level.'**
  String get notInMainNoLevel;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @playlistOrder.
  ///
  /// In en, this message translates to:
  /// **'Playlist order'**
  String get playlistOrder;

  /// No description provided for @playAction.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playAction;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @queue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queue;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navGenres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get navGenres;

  /// No description provided for @navArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get navArtists;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @homeYourPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Your playlists'**
  String get homeYourPlaylists;

  /// No description provided for @homeLiked.
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get homeLiked;

  /// No description provided for @homeLikedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 track} other{{count} tracks}} · levels 2–5'**
  String homeLikedSubtitle(int count);

  /// No description provided for @homeEmptyPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists you create with PlayTier will appear here.'**
  String get homeEmptyPlaylists;

  /// No description provided for @playlistShowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Show playing track'**
  String get playlistShowPlaying;

  /// No description provided for @playlistCheckChanges.
  ///
  /// In en, this message translates to:
  /// **'Check for changes'**
  String get playlistCheckChanges;

  /// No description provided for @playlistKindPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get playlistKindPlaylist;

  /// No description provided for @playlistKindGenre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get playlistKindGenre;

  /// No description provided for @playlistKindArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get playlistKindArtist;

  /// No description provided for @playlistAddedToQueue.
  ///
  /// In en, this message translates to:
  /// **'Added to queue.'**
  String get playlistAddedToQueue;

  /// No description provided for @playlistRemovedFrom.
  ///
  /// In en, this message translates to:
  /// **'Removed from {name}.'**
  String playlistRemovedFrom(String name);

  /// No description provided for @playlistRemoveMainTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove from main playlist?'**
  String get playlistRemoveMainTitle;

  /// No description provided for @playlistRemoveMainBody.
  ///
  /// In en, this message translates to:
  /// **'\"{track}\" will be removed from your main playlist in Spotify, from its genre and artist playlists, and its like level will be lost.'**
  String playlistRemoveMainBody(String track);

  /// No description provided for @playlistEmptyLevelsHidden.
  ///
  /// In en, this message translates to:
  /// **'Every level is hidden. Turn one on above.'**
  String get playlistEmptyLevelsHidden;

  /// No description provided for @playlistEmptyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No tracks match these filters.'**
  String get playlistEmptyNoMatch;

  /// No description provided for @playlistEmptyLiked.
  ///
  /// In en, this message translates to:
  /// **'No liked tracks yet. Give a track 2 or more stars in Now Playing or from its options.'**
  String get playlistEmptyLiked;

  /// No description provided for @playlistEmptyVirtual.
  ///
  /// In en, this message translates to:
  /// **'No tracks left here. They were removed from the main playlist.'**
  String get playlistEmptyVirtual;

  /// No description provided for @playlistEmptyNoTracks.
  ///
  /// In en, this message translates to:
  /// **'This playlist has no playable tracks yet.'**
  String get playlistEmptyNoTracks;

  /// No description provided for @playlistHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 track} other{{count} tracks}} · {duration}'**
  String playlistHeaderSubtitle(int count, String duration);

  /// No description provided for @shuffleNormal.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffleNormal;

  /// No description provided for @shuffleByLevels.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by levels'**
  String get shuffleByLevels;

  /// No description provided for @shuffleNormalDescription.
  ///
  /// In en, this message translates to:
  /// **'Shuffle: every song once'**
  String get shuffleNormalDescription;

  /// No description provided for @shuffleByLevelsDescription.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by levels: ★N plays N times'**
  String get shuffleByLevelsDescription;

  /// No description provided for @shuffleMode.
  ///
  /// In en, this message translates to:
  /// **'Shuffle mode'**
  String get shuffleMode;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @newSubplaylist.
  ///
  /// In en, this message translates to:
  /// **'New subplaylist'**
  String get newSubplaylist;

  /// No description provided for @filtersShownOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} tracks'**
  String filtersShownOfTotal(int shown, int total);

  /// No description provided for @filtersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 filter} other{{count} filters}}'**
  String filtersCount(int count);

  /// No description provided for @createPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Create playlist'**
  String get createPlaylist;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortDateAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get sortDateAdded;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sortTitle;

  /// No description provided for @sortArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get sortArtist;

  /// No description provided for @sortAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get sortAlbum;

  /// No description provided for @sortDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get sortDuration;

  /// No description provided for @removeFromPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get removeFromPlaylist;

  /// No description provided for @nowPlayingNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is playing. Open Spotify on a device, or play a playlist from PlayTier.'**
  String get nowPlayingNothing;

  /// No description provided for @openSpotify.
  ///
  /// In en, this message translates to:
  /// **'Open Spotify'**
  String get openSpotify;

  /// No description provided for @playingFrom.
  ///
  /// In en, this message translates to:
  /// **'Playing from'**
  String get playingFrom;

  /// No description provided for @openInSpotify.
  ///
  /// In en, this message translates to:
  /// **'Open in Spotify'**
  String get openInSpotify;

  /// No description provided for @nowPlayingNotInMain.
  ///
  /// In en, this message translates to:
  /// **'Not in your main playlist, so it has no level yet.'**
  String get nowPlayingNotInMain;

  /// No description provided for @addToMain.
  ///
  /// In en, this message translates to:
  /// **'Add to main playlist'**
  String get addToMain;

  /// No description provided for @addedToMainWaiting.
  ///
  /// In en, this message translates to:
  /// **'Added to your main playlist. The stars turn on in a moment.'**
  String get addedToMainWaiting;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyrics;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @chooseDevice.
  ///
  /// In en, this message translates to:
  /// **'Choose device'**
  String get chooseDevice;

  /// No description provided for @repeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat: off'**
  String get repeatOff;

  /// No description provided for @repeatPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Repeat: playlist'**
  String get repeatPlaylist;

  /// No description provided for @repeatTrack.
  ///
  /// In en, this message translates to:
  /// **'Repeat: track'**
  String get repeatTrack;

  /// No description provided for @queueNextInQueue.
  ///
  /// In en, this message translates to:
  /// **'Next in queue'**
  String get queueNextInQueue;

  /// No description provided for @queueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Play or shuffle a list in PlayTier to see what comes next.'**
  String get queueEmpty;

  /// No description provided for @queueLost.
  ///
  /// In en, this message translates to:
  /// **'Something PlayTier did not start is playing, so what comes next is unknown. The queue comes back when the list PlayTier started plays again.'**
  String get queueLost;

  /// No description provided for @queueNextFrom.
  ///
  /// In en, this message translates to:
  /// **'Next from {name}'**
  String queueNextFrom(String name);

  /// No description provided for @queueCannotJump.
  ///
  /// In en, this message translates to:
  /// **'Started with Play: to start from another track, tap it in the playlist.'**
  String get queueCannotJump;

  /// No description provided for @queueLastTrack.
  ///
  /// In en, this message translates to:
  /// **'This is the last track of the list.'**
  String get queueLastTrack;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String onboardingStep(int step, int total);

  /// No description provided for @onboardingWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to PlayTier'**
  String get onboardingWelcome;

  /// No description provided for @onboardingLoggedOut.
  ///
  /// In en, this message translates to:
  /// **'You are logged out of Spotify (logged out or the session expired). Log in again to continue: your levels and playlists are still here.'**
  String get onboardingLoggedOut;

  /// No description provided for @onboardingLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'Log in with your Spotify Premium account to start.'**
  String get onboardingLoginPrompt;

  /// No description provided for @onboardingLogin.
  ///
  /// In en, this message translates to:
  /// **'Log in with Spotify'**
  String get onboardingLogin;

  /// No description provided for @onboardingFinishInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Finish the login in your browser…'**
  String get onboardingFinishInBrowser;

  /// No description provided for @onboardingChangeKeys.
  ///
  /// In en, this message translates to:
  /// **'Change API keys'**
  String get onboardingChangeKeys;

  /// No description provided for @onboardingContinueWithout.
  ///
  /// In en, this message translates to:
  /// **'Continue without {name}?'**
  String onboardingContinueWithout(String name);

  /// No description provided for @onboardingAddNow.
  ///
  /// In en, this message translates to:
  /// **'Add it now'**
  String get onboardingAddNow;

  /// No description provided for @onboardingApiIntro.
  ///
  /// In en, this message translates to:
  /// **'API {index} of {count}: PlayTier uses your own keys, one screen per API. You can change them later in Settings → API keys.'**
  String onboardingApiIntro(int index, int count);

  /// No description provided for @onboardingSaveAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Save and continue'**
  String get onboardingSaveAndContinue;

  /// No description provided for @onboardingMainTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your main playlist'**
  String get onboardingMainTitle;

  /// No description provided for @onboardingMainSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The Spotify playlist that holds all your music.'**
  String get onboardingMainSubtitle;

  /// No description provided for @onboardingHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'What should Home show?'**
  String get onboardingHomeTitle;

  /// No description provided for @onboardingHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Under \"Your playlists\". You can change it later in Settings.'**
  String get onboardingHomeSubtitle;

  /// No description provided for @onboardingHomeAppOnly.
  ///
  /// In en, this message translates to:
  /// **'Only PlayTier playlists'**
  String get onboardingHomeAppOnly;

  /// No description provided for @onboardingHomeAppOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Playlists you create with this app.'**
  String get onboardingHomeAppOnlySubtitle;

  /// No description provided for @onboardingHomeAll.
  ///
  /// In en, this message translates to:
  /// **'Also my Spotify playlists'**
  String get onboardingHomeAll;

  /// No description provided for @onboardingHomeAllSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your other Spotify playlists too.'**
  String get onboardingHomeAllSubtitle;

  /// No description provided for @onboardingPaletteTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a color palette'**
  String get onboardingPaletteTitle;

  /// No description provided for @onboardingPaletteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The app changes color right away. You can change it later.'**
  String get onboardingPaletteSubtitle;

  /// No description provided for @onboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get onboardingFinish;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'{service} is limiting requests right now. Wait a few minutes and try again.'**
  String errorRateLimited(String service);

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your internet connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your Spotify session expired. Log out and log in again in Settings.'**
  String get errorSessionExpired;

  /// No description provided for @errorListenBrainzToken.
  ///
  /// In en, this message translates to:
  /// **'ListenBrainz rejected your token. Paste it again in Settings → API keys (listenbrainz.org → Settings → User token).'**
  String get errorListenBrainzToken;

  /// No description provided for @errorPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start playback.'**
  String get errorPlaybackFailed;

  /// No description provided for @errorNoDevice.
  ///
  /// In en, this message translates to:
  /// **'No active Spotify device. Open Spotify and try again.'**
  String get errorNoDevice;

  /// No description provided for @errorSpotifyAppUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the Spotify app. Open it and try again.'**
  String get errorSpotifyAppUnavailable;

  /// No description provided for @errorPremiumRequired.
  ///
  /// In en, this message translates to:
  /// **'Spotify rejected the request. A Premium account is required.'**
  String get errorPremiumRequired;

  /// No description provided for @errorPlaybackRejected.
  ///
  /// In en, this message translates to:
  /// **'Spotify rejected the request. Make sure Spotify is open on that device and try again.'**
  String get errorPlaybackRejected;

  /// No description provided for @likeLevelOfMax.
  ///
  /// In en, this message translates to:
  /// **'Like level {level} of {max}'**
  String likeLevelOfMax(int level, int max);

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @playtierLogo.
  ///
  /// In en, this message translates to:
  /// **'PlayTier logo'**
  String get playtierLogo;

  /// No description provided for @apiSpotifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Spotify Client ID'**
  String get apiSpotifyTitle;

  /// No description provided for @apiSpotifyPurpose.
  ///
  /// In en, this message translates to:
  /// **'PlayTier logs in and controls Spotify through your own Spotify developer app. It is free and you only set it up once. A Spotify Premium account is required.'**
  String get apiSpotifyPurpose;

  /// No description provided for @apiSpotifyEffort.
  ///
  /// In en, this message translates to:
  /// **'Extra setup: about 5 minutes in the Spotify Developer Dashboard, then log in from PlayTier.'**
  String get apiSpotifyEffort;

  /// No description provided for @apiSpotifyUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Open the Spotify Developer Dashboard'**
  String get apiSpotifyUrlLabel;

  /// No description provided for @apiSpotifyStep1.
  ///
  /// In en, this message translates to:
  /// **'Log in to the Dashboard with your Spotify account and tap \"Create app\". Any name and description work (e.g. \"PlayTier\").'**
  String get apiSpotifyStep1;

  /// No description provided for @apiSpotifyStep2.
  ///
  /// In en, this message translates to:
  /// **'In \"Which API/SDKs are you planning to use?\" check Web API and Android.'**
  String get apiSpotifyStep2;

  /// No description provided for @apiSpotifyStep3.
  ///
  /// In en, this message translates to:
  /// **'Add these three Redirect URIs, exactly as written:'**
  String get apiSpotifyStep3;

  /// No description provided for @apiSpotifyStep4.
  ///
  /// In en, this message translates to:
  /// **'Only if you use Android: in \"Android packages\" add the package name and the SHA-1 of the PlayTier release:'**
  String get apiSpotifyStep4;

  /// No description provided for @apiSpotifyStep5.
  ///
  /// In en, this message translates to:
  /// **'Save, open \"User Management\" and add the name and e-mail of your Spotify account (and of anyone else who will use your app, up to 5 people).'**
  String get apiSpotifyStep5;

  /// No description provided for @apiSpotifyStep6.
  ///
  /// In en, this message translates to:
  /// **'Copy the Client ID from \"Basic Information\" and paste it below. No Client Secret is needed.'**
  String get apiSpotifyStep6;

  /// No description provided for @apiCopyDesktop.
  ///
  /// In en, this message translates to:
  /// **'Linux and Windows'**
  String get apiCopyDesktop;

  /// No description provided for @apiCopyPackage.
  ///
  /// In en, this message translates to:
  /// **'Package name'**
  String get apiCopyPackage;

  /// No description provided for @apiSpotifyFieldHint.
  ///
  /// In en, this message translates to:
  /// **'32 letters and numbers'**
  String get apiSpotifyFieldHint;

  /// No description provided for @apiListenBrainzTitle.
  ///
  /// In en, this message translates to:
  /// **'ListenBrainz token'**
  String get apiListenBrainzTitle;

  /// No description provided for @apiListenBrainzPurpose.
  ///
  /// In en, this message translates to:
  /// **'Discover uses ListenBrainz to find new music from your artists and genres, music you could like and music outside your usual taste.'**
  String get apiListenBrainzPurpose;

  /// No description provided for @apiListenBrainzEffort.
  ///
  /// In en, this message translates to:
  /// **'Only log in: create a free account (or log in) and copy your token. No other setup.'**
  String get apiListenBrainzEffort;

  /// No description provided for @apiListenBrainzUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Open ListenBrainz settings'**
  String get apiListenBrainzUrlLabel;

  /// No description provided for @apiListenBrainzStep1.
  ///
  /// In en, this message translates to:
  /// **'Log in to listenbrainz.org (it uses a free MusicBrainz account; create one if you have none).'**
  String get apiListenBrainzStep1;

  /// No description provided for @apiListenBrainzStep2.
  ///
  /// In en, this message translates to:
  /// **'Open Settings and copy your \"User token\".'**
  String get apiListenBrainzStep2;

  /// No description provided for @apiListenBrainzStep3.
  ///
  /// In en, this message translates to:
  /// **'Paste it below.'**
  String get apiListenBrainzStep3;

  /// No description provided for @apiListenBrainzFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Paste your ListenBrainz user token'**
  String get apiListenBrainzFieldHint;

  /// No description provided for @apiListenBrainzMissing.
  ///
  /// In en, this message translates to:
  /// **'Without a token, Discover is not available (New music from your artists, from your genres, Music you could like, Music to try and your own artists and genres). Everything else works, and you can add it later in Settings → API keys.'**
  String get apiListenBrainzMissing;

  /// No description provided for @apiKeySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the key. Try again.'**
  String get apiKeySaveFailed;

  /// No description provided for @apiKeyInvalidClientId.
  ///
  /// In en, this message translates to:
  /// **'This is not a Client ID: it has 32 letters and numbers (0–9, a–f). Copy it from your app in the Spotify Dashboard.'**
  String get apiKeyInvalidClientId;

  /// No description provided for @apiKeyTokenEmpty.
  ///
  /// In en, this message translates to:
  /// **'Paste your ListenBrainz token first.'**
  String get apiKeyTokenEmpty;

  /// No description provided for @apiKeyTokenRejected.
  ///
  /// In en, this message translates to:
  /// **'ListenBrainz did not accept this token. Copy it again from listenbrainz.org → Settings → User token.'**
  String get apiKeyTokenRejected;

  /// No description provided for @apiKeyChangeAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Use another Spotify app?'**
  String get apiKeyChangeAppTitle;

  /// No description provided for @apiKeyChangeAppBody.
  ///
  /// In en, this message translates to:
  /// **'Your session belongs to the current Client ID, so you will be logged out and need to log in again. Your levels and playlists stay on this device.'**
  String get apiKeyChangeAppBody;

  /// No description provided for @apiKeySaveAndLogOut.
  ///
  /// In en, this message translates to:
  /// **'Save and log out'**
  String get apiKeySaveAndLogOut;

  /// No description provided for @apiKeySaved.
  ///
  /// In en, this message translates to:
  /// **'{title} saved'**
  String apiKeySaved(String title);

  /// No description provided for @apiKeyRemoved.
  ///
  /// In en, this message translates to:
  /// **'{title} removed. {service} features are off.'**
  String apiKeyRemoved(String title, String service);

  /// No description provided for @missingApiTitle.
  ///
  /// In en, this message translates to:
  /// **'{feature} needs a {title}'**
  String missingApiTitle(String feature, String title);

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @missingApiAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {service} key'**
  String missingApiAdd(String service);

  /// No description provided for @apiKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get apiKeyRequired;

  /// No description provided for @apiKeyOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get apiKeyOptional;

  /// No description provided for @apiKeyRequiredNotSet.
  ///
  /// In en, this message translates to:
  /// **'Required · not set'**
  String get apiKeyRequiredNotSet;

  /// No description provided for @apiKeyOptionalNotSet.
  ///
  /// In en, this message translates to:
  /// **'Optional · not set: {service} features are off'**
  String apiKeyOptionalNotSet(String service);

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @showToken.
  ///
  /// In en, this message translates to:
  /// **'Show token'**
  String get showToken;

  /// No description provided for @hideToken.
  ///
  /// In en, this message translates to:
  /// **'Hide token'**
  String get hideToken;

  /// No description provided for @copiedValue.
  ///
  /// In en, this message translates to:
  /// **'{label} copied'**
  String copiedValue(String label);

  /// No description provided for @copyValue.
  ///
  /// In en, this message translates to:
  /// **'Copy {label}'**
  String copyValue(String label);

  /// No description provided for @settingsApiKeys.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get settingsApiKeys;

  /// No description provided for @settingsLikeLevels.
  ///
  /// In en, this message translates to:
  /// **'Like levels'**
  String get settingsLikeLevels;

  /// No description provided for @settingsPlaybackCover.
  ///
  /// In en, this message translates to:
  /// **'Playback cover'**
  String get settingsPlaybackCover;

  /// No description provided for @settingsPalette.
  ///
  /// In en, this message translates to:
  /// **'Palette'**
  String get settingsPalette;

  /// No description provided for @settingsLyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get settingsLyrics;

  /// No description provided for @settingsShowLyrics.
  ///
  /// In en, this message translates to:
  /// **'Show lyrics'**
  String get settingsShowLyrics;

  /// No description provided for @settingsShowLyricsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lyrics button in Now Playing (synced lyrics from LRCLIB).'**
  String get settingsShowLyricsSubtitle;

  /// No description provided for @aboutUseSpotify.
  ///
  /// In en, this message translates to:
  /// **'Your playlists, track data and playback'**
  String get aboutUseSpotify;

  /// No description provided for @aboutUseMusicBrainz.
  ///
  /// In en, this message translates to:
  /// **'Genres, artist search and links'**
  String get aboutUseMusicBrainz;

  /// No description provided for @aboutUseListenBrainz.
  ///
  /// In en, this message translates to:
  /// **'Discover: popular and similar music'**
  String get aboutUseListenBrainz;

  /// No description provided for @aboutUseWikipedia.
  ///
  /// In en, this message translates to:
  /// **'Artist biographies (CC BY-SA)'**
  String get aboutUseWikipedia;

  /// No description provided for @aboutUseLrcLib.
  ///
  /// In en, this message translates to:
  /// **'Synced lyrics'**
  String get aboutUseLrcLib;

  /// No description provided for @aboutNotAffiliated.
  ///
  /// In en, this message translates to:
  /// **'Not affiliated with or endorsed by Spotify.'**
  String get aboutNotAffiliated;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About {name} {version}'**
  String aboutApp(String name, String version);

  /// No description provided for @aboutSourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get aboutSourceCode;

  /// No description provided for @aboutDataFrom.
  ///
  /// In en, this message translates to:
  /// **'Data from {source}'**
  String aboutDataFrom(String source);

  /// No description provided for @settingsLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsLibrary;

  /// No description provided for @settingsMainPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Main playlist'**
  String get settingsMainPlaylist;

  /// No description provided for @settingsNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Not selected'**
  String get settingsNotSelected;

  /// No description provided for @settingsShowSpotifyPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Show my other Spotify playlists in Home'**
  String get settingsShowSpotifyPlaylists;

  /// No description provided for @settingsShowSpotifyPlaylistsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off: only playlists created with PlayTier'**
  String get settingsShowSpotifyPlaylistsSubtitle;

  /// No description provided for @settingsSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get settingsSyncNow;

  /// No description provided for @settingsLastSync.
  ///
  /// In en, this message translates to:
  /// **'Last sync: {date}'**
  String settingsLastSync(String date);

  /// No description provided for @settingsNever.
  ///
  /// In en, this message translates to:
  /// **'never'**
  String get settingsNever;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @settingsLogOutSpotify.
  ///
  /// In en, this message translates to:
  /// **'Log out of Spotify'**
  String get settingsLogOutSpotify;

  /// No description provided for @settingsLogOutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Levels and settings stay on this device'**
  String get settingsLogOutSubtitle;

  /// No description provided for @errorLoadPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Could not load your playlists.'**
  String get errorLoadPlaylists;

  /// No description provided for @settingsUseAsMainTitle.
  ///
  /// In en, this message translates to:
  /// **'Use \"{name}\" as main playlist?'**
  String settingsUseAsMainTitle(String name);

  /// No description provided for @settingsUseAsMainBody.
  ///
  /// In en, this message translates to:
  /// **'Tracks that are not in it leave PlayTier, and their like levels are deleted. Export your like levels first if you may come back.'**
  String get settingsUseAsMainBody;

  /// No description provided for @settingsChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get settingsChange;

  /// No description provided for @settingsLogOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get settingsLogOutTitle;

  /// No description provided for @settingsLogOutBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to log in to Spotify again. Your levels, playlists and settings stay on this device.'**
  String get settingsLogOutBody;

  /// No description provided for @settingsLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get settingsLogOut;

  /// No description provided for @levelsExport.
  ///
  /// In en, this message translates to:
  /// **'Export like levels'**
  String get levelsExport;

  /// No description provided for @levelsExportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Levels 2–5 and permanent playlists, to copy to another device'**
  String get levelsExportSubtitle;

  /// No description provided for @levelsImport.
  ///
  /// In en, this message translates to:
  /// **'Import like levels'**
  String get levelsImport;

  /// No description provided for @levelsImportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Replaces the levels on this device'**
  String get levelsImportSubtitle;

  /// No description provided for @levelsImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import like levels?'**
  String get levelsImportTitle;

  /// No description provided for @levelsReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace levels'**
  String get levelsReplace;

  /// No description provided for @levelsFile.
  ///
  /// In en, this message translates to:
  /// **'Levels file'**
  String get levelsFile;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @paletteImport.
  ///
  /// In en, this message translates to:
  /// **'Import palette'**
  String get paletteImport;

  /// No description provided for @paletteImportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'From a JSON file'**
  String get paletteImportSubtitle;

  /// No description provided for @paletteImported.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get paletteImported;

  /// No description provided for @paletteBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get paletteBuiltIn;

  /// No description provided for @commonExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get commonExport;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @paletteFile.
  ///
  /// In en, this message translates to:
  /// **'Palette file'**
  String get paletteFile;

  /// No description provided for @coverImport.
  ///
  /// In en, this message translates to:
  /// **'Import cover'**
  String get coverImport;

  /// No description provided for @coverCustom.
  ///
  /// In en, this message translates to:
  /// **'Your image (JPEG or PNG)'**
  String get coverCustom;

  /// No description provided for @coverDefault.
  ///
  /// In en, this message translates to:
  /// **'Default cover · JPEG or PNG, cropped to a square'**
  String get coverDefault;

  /// No description provided for @coverUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Use default cover'**
  String get coverUseDefault;

  /// No description provided for @savedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String savedTo(String path);

  /// No description provided for @levelsImported.
  ///
  /// In en, this message translates to:
  /// **'Levels imported: {count, plural, =1{1 track} other{{count} tracks}}.'**
  String levelsImported(int count);

  /// No description provided for @levelsPlaylistsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 playlist added.} other{{count} playlists added.}}'**
  String levelsPlaylistsAdded(int count);

  /// No description provided for @levelsFileFrom.
  ///
  /// In en, this message translates to:
  /// **'File from {date}.'**
  String levelsFileFrom(String date);

  /// No description provided for @levelsWillGetLevel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 track will get its level.} other{{count} tracks will get their level.}}'**
  String levelsWillGetLevel(int count);

  /// No description provided for @levelsSkippedTracks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 track not in your main playlist (skipped).} other{{count} tracks not in your main playlist (skipped).}}'**
  String levelsSkippedTracks(int count);

  /// No description provided for @levelsOthersToOne.
  ///
  /// In en, this message translates to:
  /// **'Every other track goes back to level 1.'**
  String get levelsOthersToOne;

  /// No description provided for @levelsPlaylistsUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Permanent playlists could not be checked (no connection): only levels will be imported.'**
  String get levelsPlaylistsUnchecked;

  /// No description provided for @levelsPlaylistsToAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 permanent playlist will be added: {names}.} other{{count} permanent playlists will be added: {names}.}}'**
  String levelsPlaylistsToAdd(int count, String names);

  /// No description provided for @levelsPlaylistsKnown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 permanent playlist already in PlayTier.} other{{count} permanent playlists already in PlayTier.}}'**
  String levelsPlaylistsKnown(int count);

  /// No description provided for @levelsPlaylistsMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 permanent playlist no longer in Spotify (skipped).} other{{count} permanent playlists no longer in Spotify (skipped).}}'**
  String levelsPlaylistsMissing(int count);

  /// No description provided for @levelsError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong with the like levels.'**
  String get levelsError;

  /// No description provided for @syncAlready.
  ///
  /// In en, this message translates to:
  /// **'Already syncing.'**
  String get syncAlready;

  /// No description provided for @syncMainDone.
  ///
  /// In en, this message translates to:
  /// **'Main playlist synced.'**
  String get syncMainDone;

  /// No description provided for @syncMainChanged.
  ///
  /// In en, this message translates to:
  /// **'Main playlist: {name}.'**
  String syncMainChanged(String name);

  /// No description provided for @errorSync.
  ///
  /// In en, this message translates to:
  /// **'Could not sync with Spotify.'**
  String get errorSync;

  /// No description provided for @coverUpdated.
  ///
  /// In en, this message translates to:
  /// **'Cover updated.'**
  String get coverUpdated;

  /// No description provided for @coverRestored.
  ///
  /// In en, this message translates to:
  /// **'Default cover restored.'**
  String get coverRestored;

  /// No description provided for @coverInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG or PNG image.'**
  String get coverInvalid;

  /// No description provided for @coverNeedsLogin.
  ///
  /// In en, this message translates to:
  /// **'Saved. Log out and log in again to let PlayTier change the cover in Spotify.'**
  String get coverNeedsLogin;

  /// No description provided for @coverUploadLater.
  ///
  /// In en, this message translates to:
  /// **'Saved. It will be uploaded the next time you play something.'**
  String get coverUploadLater;

  /// No description provided for @paletteImportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Palette \"{name}\" imported.'**
  String paletteImportedMessage(String name);

  /// No description provided for @paletteDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the palette.'**
  String get paletteDeleteFailed;

  /// No description provided for @paletteImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import the palette.'**
  String get paletteImportFailed;

  /// No description provided for @paletteExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the palette.'**
  String get paletteExportFailed;

  /// No description provided for @fileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is too large.'**
  String get fileTooLarge;

  /// No description provided for @fileNotText.
  ///
  /// In en, this message translates to:
  /// **'The file is not a text file.'**
  String get fileNotText;

  /// No description provided for @fileIoError.
  ///
  /// In en, this message translates to:
  /// **'Could not read or save the file.'**
  String get fileIoError;

  /// No description provided for @paletteExport.
  ///
  /// In en, this message translates to:
  /// **'Export palette'**
  String get paletteExport;

  /// No description provided for @paletteNotJson.
  ///
  /// In en, this message translates to:
  /// **'The file is not valid JSON.'**
  String get paletteNotJson;

  /// No description provided for @paletteBuiltInName.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is a built-in palette. Rename it in the file.'**
  String paletteBuiltInName(String name);

  /// No description provided for @coverChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose a cover image'**
  String get coverChooseImage;

  /// No description provided for @filtersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersTitle;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @filtersAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get filtersAlbums;

  /// No description provided for @filtersNoMatchQuery.
  ///
  /// In en, this message translates to:
  /// **'No genre, artist or album matches \"{query}\".'**
  String filtersNoMatchQuery(String query);

  /// No description provided for @filtersReleaseYear.
  ///
  /// In en, this message translates to:
  /// **'Release year'**
  String get filtersReleaseYear;

  /// No description provided for @filtersNoTracks.
  ///
  /// In en, this message translates to:
  /// **'No tracks match'**
  String get filtersNoTracks;

  /// No description provided for @filtersShowTracks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 track} other{Show {count} tracks}}'**
  String filtersShowTracks(int count);

  /// No description provided for @filtersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search genres, artists, albums'**
  String get filtersSearchHint;

  /// No description provided for @filtersClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get filtersClearSearch;

  /// No description provided for @filtersShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get filtersShowLess;

  /// No description provided for @filtersShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all ({count})'**
  String filtersShowAll(int count);

  /// No description provided for @filtersAnyYear.
  ///
  /// In en, this message translates to:
  /// **'Any year'**
  String get filtersAnyYear;

  /// No description provided for @filtersAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get filtersAnyTime;

  /// No description provided for @filtersClearDateAdded.
  ///
  /// In en, this message translates to:
  /// **'Clear date added'**
  String get filtersClearDateAdded;

  /// No description provided for @previewPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing \"{name}\" in Spotify.'**
  String previewPlaying(String name);

  /// No description provided for @previewSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved \"{name}\" to your Spotify.'**
  String previewSaved(String name);

  /// No description provided for @removedTrack.
  ///
  /// In en, this message translates to:
  /// **'Removed \"{name}\".'**
  String removedTrack(String name);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @previewTitle.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get previewTitle;

  /// No description provided for @previewName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get previewName;

  /// No description provided for @previewNoTracks.
  ///
  /// In en, this message translates to:
  /// **'No tracks left.'**
  String get previewNoTracks;

  /// No description provided for @previewTemporary.
  ///
  /// In en, this message translates to:
  /// **'Temporary'**
  String get previewTemporary;

  /// No description provided for @previewPermanent.
  ///
  /// In en, this message translates to:
  /// **'Permanent'**
  String get previewPermanent;

  /// No description provided for @previewCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the playlist in Spotify.'**
  String get previewCreateFailed;

  /// No description provided for @browseSearchGenres.
  ///
  /// In en, this message translates to:
  /// **'Search genres'**
  String get browseSearchGenres;

  /// No description provided for @browseSearchArtists.
  ///
  /// In en, this message translates to:
  /// **'Search artists'**
  String get browseSearchArtists;

  /// No description provided for @browseNoGenres.
  ///
  /// In en, this message translates to:
  /// **'No genres yet. They appear after syncing your main playlist from Home.'**
  String get browseNoGenres;

  /// No description provided for @browseNoArtists.
  ///
  /// In en, this message translates to:
  /// **'No artists yet. They appear after syncing your main playlist from Home.'**
  String get browseNoArtists;

  /// No description provided for @browseNoGenresMatch.
  ///
  /// In en, this message translates to:
  /// **'No genres match \"{query}\".'**
  String browseNoGenresMatch(String query);

  /// No description provided for @browseNoArtistsMatch.
  ///
  /// In en, this message translates to:
  /// **'No artists match \"{query}\".'**
  String browseNoArtistsMatch(String query);

  /// No description provided for @browseLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this page.'**
  String get browseLoadFailed;

  /// No description provided for @lyricsBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the song'**
  String get lyricsBack;

  /// No description provided for @lyricsNothingPlaying.
  ///
  /// In en, this message translates to:
  /// **'Nothing is playing. Play a track to see its lyrics.'**
  String get lyricsNothingPlaying;

  /// No description provided for @lyricsNone.
  ///
  /// In en, this message translates to:
  /// **'No lyrics available'**
  String get lyricsNone;

  /// No description provided for @lyricsFromLrcLib.
  ///
  /// In en, this message translates to:
  /// **'Lyrics from LRCLIB'**
  String get lyricsFromLrcLib;

  /// No description provided for @lyricsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the lyrics.'**
  String get lyricsLoadFailed;

  /// No description provided for @aboutTheTrack.
  ///
  /// In en, this message translates to:
  /// **'About the track'**
  String get aboutTheTrack;

  /// No description provided for @aboutTheArtist.
  ///
  /// In en, this message translates to:
  /// **'About {name}'**
  String aboutTheArtist(String name);

  /// No description provided for @aboutArtistFallback.
  ///
  /// In en, this message translates to:
  /// **'the artist'**
  String get aboutArtistFallback;

  /// No description provided for @aboutNoDescription.
  ///
  /// In en, this message translates to:
  /// **'No description found for this track or artist.'**
  String get aboutNoDescription;

  /// No description provided for @readMoreWikipedia.
  ///
  /// In en, this message translates to:
  /// **'Read more on Wikipedia'**
  String get readMoreWikipedia;

  /// No description provided for @moreOnMusicBrainz.
  ///
  /// In en, this message translates to:
  /// **'More on MusicBrainz'**
  String get moreOnMusicBrainz;

  /// No description provided for @readMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get readMore;

  /// No description provided for @aboutDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get aboutDetails;

  /// No description provided for @aboutReleased.
  ///
  /// In en, this message translates to:
  /// **'Released'**
  String get aboutReleased;

  /// No description provided for @aboutLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the track info.'**
  String get aboutLoadFailed;

  /// No description provided for @devicePlayOn.
  ///
  /// In en, this message translates to:
  /// **'Play on'**
  String get devicePlayOn;

  /// No description provided for @deviceNone.
  ///
  /// In en, this message translates to:
  /// **'No devices found. Open Spotify on the device you want to use and refresh.'**
  String get deviceNone;

  /// No description provided for @devicePlayingNow.
  ///
  /// In en, this message translates to:
  /// **'Playing now'**
  String get devicePlayingNow;

  /// No description provided for @errorSaveLevel.
  ///
  /// In en, this message translates to:
  /// **'Could not save the level.'**
  String get errorSaveLevel;

  /// No description provided for @errorAddToMain.
  ///
  /// In en, this message translates to:
  /// **'Could not add the track to the main playlist.'**
  String get errorAddToMain;

  /// No description provided for @showingSavedData.
  ///
  /// In en, this message translates to:
  /// **'{reason} Showing saved data.'**
  String showingSavedData(String reason);

  /// No description provided for @errorRemoveTrack.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the track.'**
  String get errorRemoveTrack;

  /// No description provided for @errorLoadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Could not load this playlist from Spotify.'**
  String get errorLoadPlaylist;

  /// No description provided for @onboardingLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'Login failed. Please try again.'**
  String get onboardingLoginFailed;

  /// No description provided for @onboardingSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your choices.'**
  String get onboardingSaveFailed;

  /// No description provided for @discoverFromArtistsTitle.
  ///
  /// In en, this message translates to:
  /// **'New music from your artists'**
  String get discoverFromArtistsTitle;

  /// No description provided for @discoverFromArtistsDescription.
  ///
  /// In en, this message translates to:
  /// **'Popular tracks of your artists that you don\'t have yet.'**
  String get discoverFromArtistsDescription;

  /// No description provided for @discoverFromGenresTitle.
  ///
  /// In en, this message translates to:
  /// **'New music from your genres'**
  String get discoverFromGenresTitle;

  /// No description provided for @discoverFromGenresDescription.
  ///
  /// In en, this message translates to:
  /// **'Tracks from the genres you listen to the most.'**
  String get discoverFromGenresDescription;

  /// No description provided for @discoverYouCouldLikeTitle.
  ///
  /// In en, this message translates to:
  /// **'Music you could like'**
  String get discoverYouCouldLikeTitle;

  /// No description provided for @discoverYouCouldLikeDescription.
  ///
  /// In en, this message translates to:
  /// **'Similar artists and tracks, inside your taste.'**
  String get discoverYouCouldLikeDescription;

  /// No description provided for @discoverToTryTitle.
  ///
  /// In en, this message translates to:
  /// **'Music to try'**
  String get discoverToTryTitle;

  /// No description provided for @discoverToTryDescription.
  ///
  /// In en, this message translates to:
  /// **'Popular music outside your usual genres.'**
  String get discoverToTryDescription;

  /// No description provided for @discoverCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Own parameters'**
  String get discoverCustomTitle;

  /// No description provided for @discoverCustomDescription.
  ///
  /// In en, this message translates to:
  /// **'Pick artists or genres to discover from.'**
  String get discoverCustomDescription;

  /// No description provided for @discoverComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get discoverComingSoon;

  /// No description provided for @discoverFeature.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discoverFeature;

  /// No description provided for @discoverButton.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discoverButton;

  /// No description provided for @discoverWantNew.
  ///
  /// In en, this message translates to:
  /// **'Want new music? Try these:'**
  String get discoverWantNew;

  /// No description provided for @discoverNeedsToken.
  ///
  /// In en, this message translates to:
  /// **'Discover needs a free ListenBrainz token.'**
  String get discoverNeedsToken;

  /// No description provided for @discoverWorksWithout.
  ///
  /// In en, this message translates to:
  /// **'Search and every other feature work without it.'**
  String get discoverWorksWithout;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @discoverError.
  ///
  /// In en, this message translates to:
  /// **'Could not get suggestions. Check your connection and try again.'**
  String get discoverError;

  /// No description provided for @discoverEmpty.
  ///
  /// In en, this message translates to:
  /// **'No new tracks found. Try another option.'**
  String get discoverEmpty;

  /// No description provided for @discoverAnyParameter.
  ///
  /// In en, this message translates to:
  /// **'Add any artist or genre'**
  String get discoverAnyParameter;

  /// No description provided for @paramArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get paramArtist;

  /// No description provided for @paramGenre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get paramGenre;

  /// No description provided for @searchDiscoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Search & Discover'**
  String get searchDiscoverTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tracks, artists or albums'**
  String get searchHint;

  /// No description provided for @searchInThisPlaylist.
  ///
  /// In en, this message translates to:
  /// **'In this playlist'**
  String get searchInThisPlaylist;

  /// No description provided for @searchInMainPlaylist.
  ///
  /// In en, this message translates to:
  /// **'In main playlist'**
  String get searchInMainPlaylist;

  /// No description provided for @searchAddToThis.
  ///
  /// In en, this message translates to:
  /// **'Add to this playlist'**
  String get searchAddToThis;

  /// No description provided for @searchAddToMain.
  ///
  /// In en, this message translates to:
  /// **'Add to main playlist'**
  String get searchAddToMain;

  /// No description provided for @searchLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get searchLoadMore;

  /// No description provided for @searchHintTarget.
  ///
  /// In en, this message translates to:
  /// **'Search Spotify for tracks to add to this playlist.'**
  String get searchHintTarget;

  /// No description provided for @searchHintMain.
  ///
  /// In en, this message translates to:
  /// **'Search Spotify by track, artist or album.'**
  String get searchHintMain;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed. Check your connection and try again.'**
  String get searchFailed;

  /// No description provided for @searchAddToPlaylistFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add the track to this playlist. Try again.'**
  String get searchAddToPlaylistFailed;

  /// No description provided for @searchAddedNotMain.
  ///
  /// In en, this message translates to:
  /// **'Added to this playlist, but not to the main playlist.'**
  String get searchAddedNotMain;

  /// No description provided for @searchAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add the track. Try again.'**
  String get searchAddFailed;

  /// No description provided for @discoverWait.
  ///
  /// In en, this message translates to:
  /// **'Try again in {seconds} s'**
  String discoverWait(int seconds);

  /// No description provided for @discoverButtonWait.
  ///
  /// In en, this message translates to:
  /// **'Discover ({seconds} s)'**
  String discoverButtonWait(int seconds);

  /// No description provided for @discoverUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} artists or genres'**
  String discoverUpTo(int count);

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeItem(String name);

  /// No description provided for @addToTarget.
  ///
  /// In en, this message translates to:
  /// **'Add to {name}'**
  String addToTarget(String name);

  /// No description provided for @searchTypeMore.
  ///
  /// In en, this message translates to:
  /// **'Type at least {count} characters.'**
  String searchTypeMore(int count);

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\".'**
  String searchNoResults(String query);

  /// No description provided for @searchAddedToMain.
  ///
  /// In en, this message translates to:
  /// **'Added \"{name}\" to your main playlist.'**
  String searchAddedToMain(String name);

  /// No description provided for @searchAddedTo.
  ///
  /// In en, this message translates to:
  /// **'Added \"{name}\" to \"{playlist}\".'**
  String searchAddedTo(String name, String playlist);

  /// No description provided for @settingsThemeMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get settingsThemeMode;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @homeContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get homeContinue;

  /// No description provided for @homeFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String homeFrom(String name);

  /// No description provided for @homeSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your main playlist'**
  String get homeSummaryTitle;

  /// No description provided for @homeTopGenres.
  ///
  /// In en, this message translates to:
  /// **'Top genres'**
  String get homeTopGenres;

  /// No description provided for @homeTopArtists.
  ///
  /// In en, this message translates to:
  /// **'Top artists'**
  String get homeTopArtists;

  /// No description provided for @previewAutoUpdate.
  ///
  /// In en, this message translates to:
  /// **'Add new songs automatically'**
  String get previewAutoUpdate;

  /// No description provided for @previewAutoUpdateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When saved as Permanent: songs you add to your main playlist that match it join this playlist.'**
  String get previewAutoUpdateSubtitle;

  /// No description provided for @smartAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song added to {name}} other{{count} songs added to {name}}}'**
  String smartAdded(int count, String name);

  /// No description provided for @likedSongs.
  ///
  /// In en, this message translates to:
  /// **'Liked Songs'**
  String get likedSongs;

  /// No description provided for @errorLikedSongsAccess.
  ///
  /// In en, this message translates to:
  /// **'PlayTier cannot read your Liked Songs yet. Log out and log in again in Settings to allow it.'**
  String get errorLikedSongsAccess;

  /// No description provided for @likedSongsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your saved songs in Spotify'**
  String get likedSongsSubtitle;

  /// No description provided for @shuffleSmart.
  ///
  /// In en, this message translates to:
  /// **'Smart shuffle by levels'**
  String get shuffleSmart;

  /// No description provided for @shuffleSmartDescription.
  ///
  /// In en, this message translates to:
  /// **'Smart shuffle by levels: ★N plays N times, with 1 song like this list every 4'**
  String get shuffleSmartDescription;

  /// No description provided for @smartShuffleFeature.
  ///
  /// In en, this message translates to:
  /// **'Smart shuffle'**
  String get smartShuffleFeature;

  /// No description provided for @suggestion.
  ///
  /// In en, this message translates to:
  /// **'Suggestion'**
  String get suggestion;

  /// No description provided for @suggestionNotInMain.
  ///
  /// In en, this message translates to:
  /// **'Suggested by Discover: it is not in your main playlist.'**
  String get suggestionNotInMain;

  /// No description provided for @notInterested.
  ///
  /// In en, this message translates to:
  /// **'Not interested'**
  String get notInterested;

  /// No description provided for @smartShuffleWait.
  ///
  /// In en, this message translates to:
  /// **'New suggestions in {seconds} s: this round has none.'**
  String smartShuffleWait(int seconds);

  /// No description provided for @smartShuffleNone.
  ///
  /// In en, this message translates to:
  /// **'No suggestions found for this list: the round is by levels.'**
  String get smartShuffleNone;

  /// No description provided for @smartShuffleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not get suggestions: the round is by levels.'**
  String get smartShuffleFailed;

  /// No description provided for @widgetNothingPlaying.
  ///
  /// In en, this message translates to:
  /// **'Nothing playing'**
  String get widgetNothingPlaying;

  /// No description provided for @widgetNotInMain.
  ///
  /// In en, this message translates to:
  /// **'Not in your main playlist'**
  String get widgetNotInMain;

  /// No description provided for @notificationChannelName.
  ///
  /// In en, this message translates to:
  /// **'Song and level'**
  String get notificationChannelName;

  /// No description provided for @notificationLowerLevel.
  ///
  /// In en, this message translates to:
  /// **'Lower level'**
  String get notificationLowerLevel;

  /// No description provided for @notificationRaiseLevel.
  ///
  /// In en, this message translates to:
  /// **'Raise level'**
  String get notificationRaiseLevel;

  /// No description provided for @notificationOpenApp.
  ///
  /// In en, this message translates to:
  /// **'Open PlayTier'**
  String get notificationOpenApp;

  /// No description provided for @settingsNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get settingsNotification;

  /// No description provided for @settingsLevelNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification with the level'**
  String get settingsLevelNotification;

  /// No description provided for @settingsLevelNotificationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The song playing, its artists and its level, with buttons to raise or lower it. Also on the lock screen.'**
  String get settingsLevelNotificationSubtitle;

  /// No description provided for @levelNotificationDenied.
  ///
  /// In en, this message translates to:
  /// **'Android did not allow notifications. Turn them on in the app settings.'**
  String get levelNotificationDenied;

  /// No description provided for @shuffleSmartSimple.
  ///
  /// In en, this message translates to:
  /// **'Smart shuffle'**
  String get shuffleSmartSimple;

  /// No description provided for @shuffleSmartSimpleDescription.
  ///
  /// In en, this message translates to:
  /// **'Smart shuffle: every song once, with 1 song like this list every 4'**
  String get shuffleSmartSimpleDescription;

  /// No description provided for @playlistChangeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get playlistChangeCover;

  /// No description provided for @playlistChangeCoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'An image from your device, cropped to a square. It also changes in Spotify.'**
  String get playlistChangeCoverSubtitle;

  /// No description provided for @playlistCoverNeedsLogin.
  ///
  /// In en, this message translates to:
  /// **'Spotify did not allow it. Log out and log in again to let PlayTier change covers.'**
  String get playlistCoverNeedsLogin;

  /// No description provided for @playlistCoverFailed.
  ///
  /// In en, this message translates to:
  /// **'The cover could not be changed. Try again.'**
  String get playlistCoverFailed;

  /// No description provided for @appBackground.
  ///
  /// In en, this message translates to:
  /// **'App background'**
  String get appBackground;

  /// No description provided for @appBackgroundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'An image from your device behind the screens, softened so text stays readable.'**
  String get appBackgroundSubtitle;

  /// No description provided for @appBackgroundRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove background'**
  String get appBackgroundRemove;

  /// No description provided for @appBackgroundChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose a background image'**
  String get appBackgroundChooseImage;

  /// No description provided for @appBackgroundUpdated.
  ///
  /// In en, this message translates to:
  /// **'Background updated.'**
  String get appBackgroundUpdated;

  /// No description provided for @appBackgroundFailed.
  ///
  /// In en, this message translates to:
  /// **'The background could not be saved.'**
  String get appBackgroundFailed;

  /// No description provided for @smartShuffleSearching.
  ///
  /// In en, this message translates to:
  /// **'Finding suggestions…'**
  String get smartShuffleSearching;

  /// No description provided for @discoverSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching… this takes a few seconds.'**
  String get discoverSearching;

  /// No description provided for @likedChangeCoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'An image from your device, cropped to a square. Only in PlayTier: Liked is not a Spotify playlist.'**
  String get likedChangeCoverSubtitle;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'PlayTier {version} is available'**
  String updateAvailable(String version);

  /// No description provided for @updateInstalled.
  ///
  /// In en, this message translates to:
  /// **'You have {version}. Tap to open the release and download it.'**
  String updateInstalled(String version);

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get updateCheck;

  /// No description provided for @updateCheckSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Once a day, looks at the latest release on GitHub.'**
  String get updateCheckSubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
