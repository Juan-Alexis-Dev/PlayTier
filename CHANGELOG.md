# Changelog

All notable changes to PlayTier. Versions follow the milestones in [`docs/roadmap.md`](docs/roadmap.md); test reports are in [`docs/testing/`](docs/testing/).

## [2.0.0] — 2026-12-13

Second public release. It brings together the internal versions 1.1–1.4 and installs **on top of 1.0** without losing like levels, playlists, keys or the login. Test report: [`docs/testing/v2.0.md`](docs/testing/v2.0.md).

### Added
- **Languages:** Spanish and English, following the device or chosen in Settings (FR-20). Spotify names are never translated.
- **Light, dark and system mode** for every palette (FR-15.1), and an **app background** from an image on the device (FR-15.7).
- **New Home:** current track (or "Continue") header, quick shuffle buttons, main playlist summary with top genres and artists, your playlists; loading skeletons on every screen.
- **Queue view** that follows playback, lets you jump to a song and is kept after closing the app (FR-18); the **playing song is highlighted** in lists (FR-11.11).
- **Saved sort** per playlist (FR-5.6) and **search in the filter panel** (FR-5.7).
- **Shuffle modes** (FR-4.8): Shuffle, Shuffle by levels, Smart shuffle and Smart shuffle by levels.
- **Smart shuffle** (FR-19): about 1 suggestion every 4 songs, like the list on screen; marked in the queue, with **Save to main playlist** and **Not interested**.
- **Smart playlists** (FR-17, FR-8.3): permanent playlists from filters can add new matching songs after each sync. Levels file **version 2** saves them (version 1 files still import).
- **Liked Songs as the main playlist** (FR-16).
- **Change cover** of the main playlist, subplaylists and own playlists from an image on the device; the Liked page gets its own local cover (FR-24).
- **Android:** home screen widget with the current song, cover and stars (FR-21), and a notification with **Raise level** / **Lower level**, also on the lock screen (FR-22).
- **New-version notice** from GitHub Releases, once a day, in Settings → About (FR-23).
- Progress bar and texts while a smart shuffle or a Discover mode is starting.

### Changed
- **Covers:** the image closest to 300 px, kept in a disk cache and decoded at the size shown (NFR-11).
- Smart shuffle suggestions come only from the artists and genres of the list on screen, with a new search on every start (60 s between searches).
- Without a ListenBrainz token, a smart shuffle plays its mode without suggestions (it was always the normal shuffle).
- Playlist and playback covers apply the EXIF rotation of phone photos.
- Database schema 2 → 4 (automatic migration; the main playlist is downloaded once again after the update).

### Fixed
- Android: covers were missing in Home, the mini-player and Now Playing (the App Remote gives an image URI, now turned into its URL).
- The database upgrade no longer stops the app from opening when a previous upgrade was left half way ("duplicate column name").

### Notes for 1.0 users
- Install on top of 1.0; do not uninstall (on Android that deletes the like levels).
- Choosing **Liked Songs** as the main playlist needs one logout/login (new Spotify permissions `user-library-read` and `user-library-modify`).

## [1.0.0] — 2026-12-06

First public release: packages for Android, Linux and Windows that anyone with Spotify Premium can install and set up.

### Added
- **API keys in the app.** On first launch, one screen per API explains what it is for, where to get it and what to do (with buttons to copy the redirect URIs, package name and SHA-1). The Spotify Client ID is required; the ListenBrainz token is optional and can be skipped. Both can be changed in **Settings → API keys**, and Discover asks for the token when it is missing. Keys are kept in the system's secure storage; `config.json` is now optional.
- **Error and empty states on every screen:** no network, rate limits (with the service name), expired session, no Spotify device (with "Open Spotify"), invalid ListenBrainz token, empty playlists and filters with no results ("Clear filters", "Add music").
- **Accessibility:** large system font sizes without overflow, labels on every button, contrast checked for every palette; imported palettes are checked with the secondary text color too.
- **App name, logo and icons** on Android (adaptive and themed), Linux (launcher and window) and Windows.
- **Release packages:** signed Android APK, Linux tar.gz with `install.sh`, AppImage and Windows zip (Visual C++ runtime included), built with `tool/build_release.sh` and `tool/build_windows.ps1`, with SHA-256 checksums.
- **Final README** with a setup guide, file formats, architecture and attributions; `CHANGELOG.md`.
- Benchmark (`tool/benchmark.dart`) and performance tests: filters, sorting, facets and shuffle under 200 ms with 2,000 songs.

### Changed
- **Weighted shuffle about 30× faster** (priority queue instead of a full scan per pick), with exactly the same order for the same seed.
- Public packages are built **without personal keys**.

### Fixed
- Linux release build: crash of the Dart AOT compiler in `PlaybackRepository`.

## [0.8.0] — 2026-12-02

### Added
- Tap a song in any list to play from there; the next songs are the queue.
- Song options: **Add to queue** and **Remove from playlist**.
- Default cover for the playback playlist, or your own image from Settings.
- Discover with any artist or genre, also outside your library.

### Changed
- **Last.fm replaced by MusicBrainz, ListenBrainz and Wikipedia** (free), because the Last.fm API needs a Pro account since 2026-12-01.

### Fixed
- Play and Shuffle sometimes started the previous list or without shuffle; Play now follows the order on screen.
- Android: Now Playing and the mini-player resync after the app comes back from the background or Spotify is closed.

## [0.7.0]

### Added
- Song info sheet (About), **synced lyrics** from LRCLIB, importable/exportable **palettes**, **levels file** to copy like levels between devices, complete Settings.

### Fixed
- Slider and lyrics lagged after pause or seek.

## [0.6.1]

### Changed
- **API budget:** request counter, adaptive desktop polling, "Add to main" without downloading the whole playlist, Discover cache and cooldown, search debounce and cache. Fixes `429` quota errors seen in v0.6.

## [0.6.0]

### Added
- **Discover:** new music from your artists, from your genres, music you could like, music to try, and your own artists and genres; results open in the preview to play or save.

## [0.5.0]

### Added
- Spotify search with an "already in your main playlist" mark; **Add music** for permanent playlists.

## [0.4.0]

### Added
- **Genres** and **Artists** tabs: virtual playlists built from the main playlist, with genres completed from external sources.

## [0.3.0]

### Added
- **Like levels 1–5**, **weighted shuffle** with rounds, mini-player and Now Playing, Liked page with level filter, levels from any list, device picker.

## [0.2.0]

### Added
- Filters (genre, artist, album, level, year, date added) and sorting; preview to create **temporary or permanent** playlists.

## [0.1.0]

### Added
- Foundation: Spotify login (PKCE), onboarding, sync of the main playlist (only when it changes), playlist screen and Home; dark theme with palettes; Android, Linux and Windows.

[1.0.0]: https://github.com/Juan-Alexis-Dev/PlayTier/releases/tag/v1.0.0
[0.8.0]: https://github.com/Juan-Alexis-Dev/PlayTier/releases/tag/v0.8.0
