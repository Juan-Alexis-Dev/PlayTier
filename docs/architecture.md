# Music Program — Architecture

> Companion to [`requirements.md`](requirements.md). Last updated: 2026-12-02

## 1. Decision

**Pattern:** MVVM (Model–View–ViewModel) with Repositories and Services, plus a pure-Dart **domain** layer.
**State management / dependency injection:** `provider` (`ChangeNotifier` ViewModels).
**Folder strategy:** feature-first for the UI, layer-first for data and domain.

## 2. Why MVVM

| Reason | Detail |
|---|---|
| Official recommendation | It is the architecture described in Flutter's official app architecture guide (Views, ViewModels, Repositories, Services), so it is easy to justify and to find documentation for. |
| Right size for a solo project | Clean Architecture adds a use-case class per action; BLoC adds events/states per screen. For one developer that is mostly boilerplate. MVVM keeps only the layers this app actually needs. |
| Separates UI from logic | Views only draw; ViewModels hold screen state; all data access goes through repositories. Changing a screen never touches API code and vice versa. |
| Testable | The core features of this app (filters, sorting, weighted shuffle, LRC parsing, palette validation) live in a pure-Dart domain layer and are unit-tested without emulator, network or Flutter. |
| Handles platform differences cleanly | Playback differs on Android vs desktop. A `PlaybackService` interface with two implementations hides that from the rest of the app. |
| Fits Provider | `ChangeNotifier` ViewModels + `Provider` is the pairing used in the official guide, and the author already knows Provider. |

**Alternatives considered:** Clean Architecture (too much boilerplate for the size), BLoC (heavier learning curve and code per screen), Riverpod (cleaner DI, but a new tool to learn; can be adopted later because the layering stays the same).

## 3. Layers

```
┌──────────────────────── UI LAYER (features/) ────────────────────────┐
│  View (Widget)  ──user action──►  ViewModel (ChangeNotifier)         │
│        ▲                               │                             │
│        └────── notifyListeners() ──────┘                             │
└────────────────────────────────────────┬─────────────────────────────┘
                                         │ calls methods / listens to streams
┌──────────────────────── DATA LAYER (data/) ──────────────────────────┐
│  Repositories  — single source of truth per data type,               │
│                  combine sources, cache, map errors to Result        │
│        │                                                             │
│  Services      — thin wrappers: one per external system              │
│     (Spotify, MusicBrainz, ListenBrainz, Wikipedia, LRCLIB, DB, …)   │
└──────────────────────────────────────────────────────────────────────┘

┌──────────────────────── DOMAIN (domain/) — pure Dart ────────────────┐
│  Models (immutable data) + Engines (pure functions)                  │
│  Used by every layer. Imports nothing from Flutter or data/.         │
└──────────────────────────────────────────────────────────────────────┘
```

### Responsibilities and rules

| Layer | Does | Never does |
|---|---|---|
| **View** | Builds widgets from ViewModel state; forwards user actions. | Business logic, HTTP, database access. |
| **ViewModel** | Holds screen state (loading, data, error); calls repositories and engines; exposes simple methods (`applyFilters()`, `shuffle()`). | Import services, parse JSON, build widgets. |
| **Repository** | Decides where data comes from (cache vs API), keeps cache in sync, merges sources (Spotify + music data), retries, returns `Result<T>`. | Hold UI state, import Flutter widgets. |
| **Service** | Talks to one external system; converts JSON ↔ DTOs. | Business rules, combining sources. |
| **Domain** | Models and pure algorithms. | Any I/O, any Flutter import. |

**Dependency direction:** `features → repositories → services`. Everything may import `domain`. Nothing imports `features`.

**Errors:** repositories catch exceptions and return `Result<T>` (`Ok` / `Error`). ViewModels turn errors into UI state (message + retry). No exception crosses into a View.

**Reactive data:** repositories expose `Stream`s from drift's watch queries (e.g. tracks, levels). When sync writes to the DB, every screen listening updates automatically.

## 4. Information flows

### 4.1 Startup and sync
1. `main.dart` loads config, builds services and repositories (`app/dependencies.dart`), runs `App`.
2. Router asks `AuthRepository`: no session → Onboarding; session → Home.
3. `HomeViewModel` calls `LibraryRepository.syncIfChanged()`.
4. `LibraryRepository` → `SpotifyApiService.getPlaylist(mainId)` → compares `snapshot_id` with `sync_state`.
5. If changed → fetches items page by page → writes `tracks`, `artists`, `track_artists`; deletes removed tracks and their levels (FR-2.4); new tracks get level 1.
6. `GenreRepository.enrichMissing()` → Spotify artist genres → else MusicBrainz genres → writes `artist_genres`.
7. DB streams emit → Home, Browse and Playlist ViewModels refresh.

### 4.2 Filter, sort and weighted shuffle
1. `PlaylistScreen` → user opens the filter sheet → `FilterViewModel` builds a `FilterCriteria`.
2. `PlaylistViewModel` takes tracks (`LibraryRepository`) + levels (`LevelsRepository`) → `FilterEngine.apply()` → `SortEngine.sort()` → `notifyListeners()`.
3. User taps **Shuffle** → `PlaybackRepository.playShuffled(tracks)`:
   - `WeightedShuffle.generate(tracks, levels)` builds the order (FR-4).
   - `PlaylistRepository.writePlaybackPlaylist(order)` replaces the private playback playlist (chunks ≤100).
   - `PlaybackService.playContext(playbackPlaylistUri, shuffle: false)`.
4. `PlaybackRepository` watches the player state; near the end of a round, it generates and writes the next one.

### 4.3 Setting a like level
`LevelStars` (widget) → `PlayerViewModel.setLevel(n)` → `LevelsRepository.setLevel(trackId, n)` → DB → Liked page and any open playlist update through streams.

### 4.4 Discover
1. `DiscoverViewModel.run(mode, params)` → `DiscoverRepository`.
2. Repository calls `MusicDataSource` (`OpenMusicService`: MusicBrainz ids → ListenBrainz top tracks / tag tracks / similar artists / charts), matches each result with `SpotifyApiService.search()` (≤ 40 searches, disk cache), removes tracks already in the main playlist.
3. Returns a `PlaylistDraft` → router opens `PreviewScreen`.
4. `PreviewViewModel`: rename, remove tracks → **Temporary** (`PlaybackRepository.playTracks`) or **Permanent** (`PlaylistRepository.createPermanent`).
5. Own parameters: `DiscoverViewModel.searchSuggestions()` → library first, then `DiscoverParameterRepository.search()` (MusicBrainz artist search + genre list) after a 600 ms debounce.

### 4.4b Music data (v0.8)
```
DiscoverRepository / DiscoverParameterRepository / AboutRepository
        └──► MusicDataSource (interface)
                 └── OpenMusicService   (MusicBrainz + ListenBrainz + Wikipedia, free)
```
`OpenMusicService` caches artist ids (name → MusicBrainz id) for the session; MusicBrainz is queued at 1 request/s. `LastFmService` was removed in v1.1 (Last.fm API keys need a Pro account since 2026-12-01). ListenBrainz needs `LISTENBRAINZ_TOKEN`; without it `app/dependencies.dart` passes no source to `DiscoverRepository` and Discover shows how to add the token.

### 4.4c Starting playback (v0.8)
`PlaybackRepository.playList / playTracks / playShuffled` run one at a time (the newest request wins). After writing the playback playlist, `_startChecked` watches the player state for the expected first track and starts the playlist again (≤ 2 times) if Spotify still plays the old content. After each write, `PlaybackCoverRepository.ensureUploaded()` uploads the cover once.

### 4.5 Lyrics
1. `LyricsViewModel` gets current track from `PlayerViewModel`.
2. `LyricsRepository.get(track)` → `lyrics_cache` → else `LrcLibService` → `LrcParser.parse()` → `Lyrics` (list of timed lines).
3. Listens to `PlaybackRepository.position` stream → `LyricsSync.currentLine(lines, position)` → highlights and scrolls.

### 4.6 Playback on each platform
```
PlaybackRepository ──► PlaybackService (abstract)
                           ├── AppRemotePlaybackService   (Android, spotify_sdk, push updates)
                           └── ConnectPlaybackService     (Linux/Windows, Web API, poll every few
                                                           seconds + local timer interpolation)
```
`app/dependencies.dart` picks the implementation with `Platform.isAndroid`.

### 4.7 Authentication and tokens
1. `AuthRepository.login()` → `SpotifyAuthService.login()`: PKCE (`crypto`), opens the browser (`url_launcher`), receives the redirect on a loopback `HttpServer` (desktop) or through `app_links` (Android), exchanges the code.
2. Tokens (`SpotifyTokens` DTO) are stored as JSON in `SecureStorageService`.
3. `SpotifyHttpClient` (an `http.BaseClient`) gets tokens through callbacks to `AuthRepository.getAccessToken()` / `refreshAccessToken()`: adds the bearer header, refreshes once on `401`, waits `Retry-After` / exponential backoff on `429`.
4. Parallel refreshes share one future; an `invalid_grant` refresh error logs the user out.
5. Scopes include `ugc-image-upload` since v0.8 (playback cover); older sessions need one new login.

## 5. Provider setup

| Scope | What | How |
|---|---|---|
| App-wide, immutable | Services and repositories | `Provider<T>` in a `MultiProvider` at the root |
| App-wide, mutable | `PlayerViewModel` (mini-player + Now Playing), `SettingsViewModel` (theme, options) | `ChangeNotifierProvider` at the root |
| Per screen | Every other ViewModel | `ChangeNotifierProvider` created by the route, disposed when the screen closes |

ViewModels receive repositories through their constructor (`context.read<LibraryRepository>()` in the route builder), so tests can pass mocks.

## 6. Folder structure and file responsibilities

```
music_program/
├── lib/
│   ├── main.dart
│   ├── app/
│   ├── domain/
│   ├── data/
│   ├── features/
│   └── shared/
├── test/
├── tool/
├── docs/
├── .github/workflows/
├── config.example.json
├── analysis_options.yaml
├── pubspec.yaml
├── README.md
└── LICENSE
```

### `lib/main.dart`
Only file directly in `lib/`. Initializes Flutter bindings, loads `AppConfig`, builds dependencies, calls `runApp(App())`.

### `lib/app/` — application wiring

| File | Responsibility |
|---|---|
| `app.dart` | Root widget: `MaterialApp.router` with the active theme from `SettingsViewModel`. |
| `router.dart` | `go_router` config: shell route with the 5 tabs (Home, Search & Discover, Genres, Artists, Settings) + routes for playlist, preview, now playing, lyrics, onboarding. Redirects to onboarding if not logged in. |
| `dependencies.dart` | Creates services and repositories, chooses the `PlaybackService` per platform, returns the provider list. |
| `config.dart` | `AppConfig`: Spotify Client ID, redirect URIs, ListenBrainz token (`LISTENBRAINZ_TOKEN`), read from `--dart-define-from-file`. |
| `app_info.dart` | App name, version and links (Settings → About). |
| `theme/app_theme.dart` | Builds `ThemeData` from a `Palette`: `dark` (`ColorScheme.fromSeed` + overrides) and `light` (seed only, FR-15.1); `app.dart` picks one with `themeMode`. |
| `theme/preset_palettes.dart` | The 5 built-in palettes (green, purple, blue, amber, coral). |
| `shell/adaptive_shell.dart` | Bottom navigation bar on narrow screens, `NavigationRail` on wide screens; hosts the mini-player. |

### `lib/domain/` — pure Dart

**`models/`** (immutable classes)

| File | Contents |
|---|---|
| `track.dart` | Id, URI, name, artist ids, album, duration, release date, `addedAt`, cover URL. |
| `artist.dart` | Id, name, genres. |
| `playlist_summary.dart` | Id, name, cover, track count, type (main, liked, genre, artist, permanent). |
| `like_level.dart` | Value 1–5 with validation. |
| `app_language.dart` | Language chosen in Settings: system, Spanish, English (FR-20.1); saved in `settings` (`language`). |
| `app_theme_mode.dart` | Mode chosen in Settings: system, light, dark (FR-15.1); saved in `settings` (`theme_mode`). |
| `shuffle_mode.dart` | Shuffle mode: normal (each track once) or by levels (FR-4.8). The last one used is saved in `settings` (`shuffle_mode`). |
| `filter_criteria.dart` | Selected genres, artists, albums, levels, year range, date-added range. |
| `smart_rule.dart` | `SmartRule` (source page + `FilterCriteria`) and `SmartPlaylist` (a permanent playlist with a rule, FR-17). |
| `sort_option.dart` | Enum of sort fields + direction. |
| `playlist_draft.dart` | Name, image, tracks — used by the preview screen. |
| `playback_state.dart` | Current track, position, playing/paused, device, context. |
| `queue_item.dart`, `play_queue.dart` | Play queue (FR-18): round items with artist names, position, "Add to queue" tracks, lost position, whether a tap can jump. |
| `track_about.dart` | What the About sheet shows: descriptions (Wikipedia biography), genres, release date, link (`moreInfoUrl`). |
| `lyrics.dart` | `Lyrics` with a list of `LyricLine` (time, text) or plain text. |
| `palette.dart` | Name, seed, overrides. |
| `levels_backup.dart` | Levels file content: levels by track id, permanent playlists, export date. |
| `discover_mode.dart` | Enum: fromArtists, fromGenres, youCouldLike, toTry, custom. |
| `result.dart` | `Result<T>` sealed class (`Ok`, `Error`). |

**`engines/`** (pure functions, 100% unit-tested)

| File | Responsibility |
|---|---|
| `filter_engine.dart` | Applies `FilterCriteria` (OR within type, AND across types). |
| `sort_engine.dart` | Sorts by `SortOption`. |
| `facet_counter.dart` | Counts genres/artists/albums in a list, ordered by frequency (filter lists, Genres/Artists pages). |
| `weighted_shuffle.dart` | Builds a round: N copies per level, ≥1 track between copies, maximized spacing, drops impossible copies. Accepts a seeded `Random` for tests. |
| `cover_encoder.dart` | JPEG/PNG → square JPEG (≤ 640 px) in base64, ≤ 256 KB for Spotify's playlist cover. |
| `image_size_picker.dart` | Picks the Spotify image to download: the smallest ≥ 300 px for track lists (NFR-11). |
| `playlist_name_generator.dart` | Provisional names from filters ("Rock + Pop · Artist X"). |
| `lrc_parser.dart` | Parses LRC text into `LyricLine`s. |
| `lyrics_sync.dart` | Finds the current line for a playback position. |
| `palette_validator.dart` | Validates imported palette JSON (hex, fields, version, WCAG contrast) and encodes palettes for export. |
| `levels_backup_codec.dart` | Encodes/decodes and validates the levels file (FR-3.5: app, version 1–2, levels 1–5, permanent playlists and the rules of smart ones, FR-17.6). |
| `smart_shuffle.dart` | Mixes suggestions into a round: 1 after every 4 tracks, no repeats (FR-19.1). |
| `smart_playlist_planner.dart` | Which new songs of the main playlist join a smart playlist, and up to when they are judged (FR-17.2, FR-17.3). |
| `smart_rule_codec.dart` | A smart playlist's rule as JSON, for `app_playlists.criteria` and the levels file (FR-17.1). |
| `text_folder.dart` | Lower case without accents for searching ("sia" → "Sía"); used by Browse and the filter search. |
| `facet_search.dart` | Filter values whose label contains the query, most frequent first (FR-5.7). |
| `queue_locator.dart` | Finds the playing track in the queue from the last position: same, next, previous, forward, then from the start (FR-18.3, FR-18.4). |
| `play_queue_codec.dart` | Saves the queue round as JSON (FR-18.2). |

### `lib/data/services/` — one per external system

| File | Responsibility |
|---|---|
| `spotify/spotify_auth_service.dart` | OAuth PKCE login, token refresh. |
| `spotify/spotify_api_service.dart` | Web API calls: playlists, items, artists, search, create playlist, player endpoints. |
| `spotify/spotify_http_client.dart` | `dio` instance with interceptors: auth header, refresh on 401, retry with backoff on 429. |
| `spotify/dto/` | JSON ↔ Dart mapping for Spotify responses. |
| `playback/playback_service.dart` | Abstract interface: play context/URIs, pause, next, previous, seek, repeat, state stream. |
| `playback/app_remote_playback_service.dart` | Android implementation (`spotify_sdk`). |
| `playback/connect_playback_service.dart` | Desktop implementation (Web API + polling + interpolation). |
| `music_data/music_data_source.dart` | `MusicDataSource` interface (12 methods: tags, top/tag/similar tracks, similar artists, charts, artist search, track/artist info). |
| `music_data/open_music_service.dart` | Free implementation: MusicBrainz + ListenBrainz + Wikipedia; artist id cache; common genres list. |
| `musicbrainz/musicbrainz_service.dart` | Artist lookup and search, genres, Wikidata link, recording search, genre list; 1 request/s queue. |
| `listenbrainz/listenbrainz_service.dart` | Top recordings of an artist, tag recordings, LB Radio (similar artists), recording names, sitewide charts; `Authorization: Token`. |
| `wikipedia/wikipedia_service.dart` | Artist summary through Wikidata or by title (English, then Spanish). |
| `lrclib/lrclib_service.dart` | Lyrics lookup by track, artist, album, duration. |
| `lrclib/lrclib_api_exception.dart` | LRCLIB error response (any status except 404). |
| `local/app_database.dart` | drift database definition and migrations (`schemaVersion` 4: v2 Discover match cache, v3 forgets `sync_state` so the 300 px covers replace the old ones, v4 adds the smart playlist columns to `app_playlists`). |
| `local/tables.dart` | Tables: `tracks`, `artists`, `track_artists`, `artist_genres`, `track_levels`, `sync_state`, `lyrics_cache`, `palettes`, `settings`, `app_playlists`. |
| `local/secure_storage_service.dart` | Stores tokens (`flutter_secure_storage`). |
| `local/file_service.dart` | Pick/save JSON files (palettes, levels file): 1 MB limit, UTF-8 without BOM; pick JPEG/PNG images (playback cover, 20 MB limit). |
| `local/file_dialogs.dart` | Interface of the open/save dialogs (faked in tests). |
| `local/file_picker_dialogs.dart` | `FileDialogs` with `file_picker` (Linux needs `zenity` or `kdialog`). |
| `local/file_service_exception.dart` | `FileServiceException` (`tooLarge`, `notText`, `io`). |

### `lib/data/repositories/`

| File | Responsibility |
|---|---|
| `auth_repository.dart` | Session state, login/logout. |
| `settings_repository.dart` | Main playlist id, Home option, lyrics on/off, level notification on/off, selected palette. |
| `library_repository.dart` | Sync main playlist (snapshot), cached tracks/artists streams, add to main, remove from main (keeps the new snapshot). |
| `genre_repository.dart` | Genre enrichment chain (Spotify → MusicBrainz). |
| `levels_repository.dart` | Get/set levels, stream of levels, delete on removal; levels file support: liked levels, count in main, replace all levels (transaction). |
| `levels_backup_repository.dart` | Levels file (FR-3.5): export to a file; import in two steps (preview summary → apply). |
| `levels_file_exception.dart` | Refused levels file, with every error for the UI. |
| `playlist_repository.dart` | User/app playlists for Home, create permanent playlists, write the playback playlist, remove a track from a playlist; permanent playlists for the levels file (list, check in Spotify, add). |
| `playback_repository.dart` | Wraps `PlaybackService`; play list / play tracks / play shuffled, one at a time with start check; round regeneration; add to queue (shuffle keeps going); jump to a queue position; position stream. Tells `PlayQueueRepository` what it starts. |
| `library_source.dart` | Where the main playlist lives (FR-16): `PlaylistSource` (snapshot_id) or `LikedSongsSource` (`/me/tracks`, `/me/library`, version from the first page); used only by `library_repository.dart`. |
| `shuffle_suggestions_repository.dart` | Suggestions for the smart shuffle: one `DiscoverRepository.similarTo` search seeded with the shuffled list, reused 30 min per list, 60 s cooldown between searches, minus "Not interested" (FR-19.2). |
| `level_widget_repository.dart` | Android home screen widget (FR-21), like Home's "Now playing" card: current track, cached cover file + level → `LevelWidgetService` (`services/widget/`, `home_widget`; does nothing on Linux and Windows). Native side: `android/.../LevelWidgetProvider.kt`, `res/layout/level_widget.xml`, `res/xml/level_widget_info.xml`. |
| `update_repository.dart` | New-version notice (FR-23): `GitHubReleaseService` (`services/github/`) once a day, `VersionCompare` against `AppInfo.version`; last answer saved in settings. |
| `playlist_cover_repository.dart` | Change cover of a Spotify playlist (FR-24): image from the device → `CoverEncoder` → `PUT /playlists/{id}/images`, then reads the new URL; emits `changes` so Home reloads. |
| `app_background_repository.dart` | App background image (FR-15.7): image from the device → `BackgroundEncoder` → settings table. Drawn by `shared/widgets/app_background.dart` from `MaterialApp.builder`. |
| `level_notification_repository.dart` | Android notification with the level (FR-22): shows the widget's `current` state through `LevelNotificationService` (`services/notification/`, method channel `playtier/level_notification`); its Lower/Raise buttons save the level with `LevelsRepository`. Native side: `android/.../LevelNotification.kt`, `LevelNotificationReceiver.kt`, `MainActivity.kt` (channel, permission), `res/layout/level_notification*.xml`. |
| `smart_playlist_repository.dart` | Adds new matching songs to smart playlists after the library changes (FR-17.2); `additions` feeds the notice in the tab shell (`features/smart/smart_notices.dart`). |
| `play_queue_repository.dart` | Queue sheet data (FR-18): what PlayTier started, followed with the player state (0 calls, only while logged in), saved in `settings` (`play_queue`, `play_queue_cursor`, `play_queue_queued`). |
| `playback_cover_repository.dart` | Cover of the playback playlist: default asset or imported image (`CoverEncoder`), uploaded once per playlist/cover. |
| `discover_parameter_repository.dart` | Own-parameter suggestions outside the library: artist search (cache 20 queries × 10 min) + genre list. |
| `search_repository.dart` | Spotify search + "already in main" flag. |
| `discover_repository.dart` | The 5 discover modes; music data → Spotify matching; exclusions; rate limits of Spotify, ListenBrainz and MusicBrainz. |
| `lyrics_repository.dart` | `lyrics_cache` → LRCLIB (`/api/get`, `/api/search` fallback) → `LrcParser`; misses cached 7 days. |
| `about_repository.dart` | About sheet data: track/artist info from `MusicDataSource` + library genres and release date; session cache. |
| `theme_repository.dart` | Imported palettes (`palettes` table); import (validate, refuse built-in names) and export of palette files through `FileService`. |
| `palette_import_exception.dart` | Refused palette file, with every error for the UI. |

### `lib/features/` — one folder per screen (View + ViewModel)

| Folder | Files | Notes |
|---|---|---|
| `onboarding/` | `onboarding_screen.dart`, `onboarding_view_model.dart` | Login → main playlist → Home option → palette. |
| `home/` | `home_screen.dart`, `home_view_model.dart` | Current track or "Continue" header, Main + Liked cards, quick Shuffle actions, main playlist summary (top genres and artists from the local streams), "Your playlists" grid. |
| `playlist/` | `playlist_screen.dart`, `playlist_view_model.dart`, `widgets/` (`playlist_header.dart`, `action_row.dart`, `track_tile.dart`, `level_filter_bar.dart`) | One screen for main, liked, genre, artist and permanent playlists. |
| `filters/` | `filter_sheet.dart`, `filter_view_model.dart` | Multi-filter panel → preview. |
| `preview/` | `preview_screen.dart`, `preview_view_model.dart` | Name, image, removable tracks, Temporary/Permanent. |
| `browse/` | `browse_screen.dart`, `browse_view_model.dart` | Genres and Artists (same screen, parameter decides content). |
| `search_discover/` | `search_discover_screen.dart`, `search_view_model.dart`, `discover_view_model.dart`, `widgets/discover_card.dart`, `widgets/parameter_chips_input.dart` | |
| `player/` | `player_view_model.dart`, `mini_player.dart`, `now_playing_screen.dart`, `about_sheet.dart`, `about_view_model.dart`, `queue_sheet.dart`, `queue_view_model.dart` | `PlayerViewModel` is app-wide. The Queue sheet opens from Now Playing and the mini-player. |
| `lyrics/` | `lyrics_screen.dart`, `lyrics_view_model.dart` | Conditional feature (FR-13.0). |
| `settings/` | `settings_screen.dart`, `settings_view_model.dart`, `library_settings_view_model.dart`, `levels_backup_view_model.dart`, `playback_cover_view_model.dart`, `widgets/library_section.dart`, `widgets/levels_backup_section.dart`, `widgets/playback_cover_section.dart`, `widgets/palette_picker.dart`, `widgets/about_section.dart` | Sections: Library + Account, Like levels, Playback cover, Palette, Lyrics, About. Library, Like levels and Playback cover have their own ViewModels. |

### `lib/l10n/` — languages (v1.2, FR-20)
`app_en.arb` (template) and `app_es.arb`; `flutter gen-l10n` (or `flutter pub get`, `generate: true`) writes `app_localizations*.dart` next to them (committed). `l10n.dart` exports them and adds `appLocalizationsDelegates` (the app's texts + `GlobalMaterialLocalizations.delegates` from material_ui; not `AppLocalizations.localizationsDelegates`, which still uses `flutter_localizations` on Flutter 3.50.1) and `context.l10n`, which falls back to English when a widget is built without the delegates (widget tests). Widgets read texts with `context.l10n.someKey`; ViewModels, repositories and helpers without a context use `AppText.current` (`app_text.dart`, updated in `MaterialApp.builder`, English by default so tests are unchanged). `discover_mode_text.dart` translates the Discover modes (the domain enum keeps English). Spotify data and genre names are never translated.

### `lib/shared/widgets/`
Reusable UI: `level_stars.dart`, `now_playing_indicator.dart` (equalizer bars of the playing track, FR-11.11), `cover_image.dart` (disk-cached cover decoded at the size shown, NFR-11), `cover_mosaic.dart`, `card_grid.dart`, `spotify_attribution.dart`, `empty_state.dart`, `error_view.dart`, `loading_view.dart`, `skeleton.dart` (loading placeholders shaped like the content: `SkeletonTrackList`, `SkeletonCardGrid`, `SkeletonParagraph`, NFR-13).

### Outside `lib/`

| Path | Purpose |
|---|---|
| `test/` | Mirrors `lib/`. Priority: `domain/engines` (unit), repositories (unit with `mocktail`), a few key screens (widget tests). |
| `tool/lyrics_coverage.dart` | Spike script: % of main playlist with synced lyrics in LRCLIB (milestone v0.0b). |
| `docs/` | `requirements.md`, `architecture.md`, `roadmap.md`, screenshots. |
| `.github/workflows/ci.yaml` | `flutter analyze` + `flutter test` on every push/PR. |
| `config.example.json` | Template for secrets; real `config.json` is git-ignored. |
| `analysis_options.yaml` | Lint rules (`flutter_lints`). |

## 7. Packages

| Need | Package |
|---|---|
| State / DI | `provider` |
| Navigation | `go_router` |
| Local DB | `drift` (+ SQLite libraries for each platform) |
| HTTP | `http` (wrapped by `SpotifyHttpClient`) |
| OAuth | `url_launcher` + `app_links` + loopback `HttpServer` + `crypto` (PKCE) |
| Token storage | `flutter_secure_storage` |
| Android playback | `spotify_sdk` |
| Files | `file_picker` |
| Images (playback cover) | `image` (crop, resize, JPEG) |
| Cover art cache (v1.1) | `cached_network_image` + `flutter_cache_manager` (`lib/shared/cover_cache.dart`: 30 days unused, max 3,000 files; sqflite index on Android, JSON on desktop) |

**Decision (2026-11-20):** `http` + `app_links` replaced the earlier proposal of `dio` + `flutter_web_auth_2`, because the v0.0a spike proved them on Android, Linux and Windows.
| Tests | `flutter_test`, `mocktail` |
| Lints | `flutter_lints` |

Exact versions and Linux/Windows compatibility are confirmed during the v0.0a spike.

## 8. Conventions

- File names `snake_case.dart`; one public class per file.
- ViewModels end in `ViewModel`, repositories in `Repository`, services in `Service`.
- No hard-coded colors or strings in widgets; colors from the theme.
- Domain classes are immutable (`final` fields, `copyWith`).
- Every engine has a test file before it is used by a ViewModel.
- Commits follow Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`).
