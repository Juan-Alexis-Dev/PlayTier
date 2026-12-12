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
