# Music Program — Roadmap

> Step-by-step plan from zero to v1.0, then to v2.0. Companion to [`requirements.md`](requirements.md) and [`architecture.md`](architecture.md).
> Last updated: 2026-12-10

## How to use this plan

- Work milestone by milestone, in order. Each milestone ends with a **Definition of done**.
- Each numbered step becomes a **GitHub issue**; each milestone becomes a **GitHub milestone**.
- One branch per issue (`feat/weighted-shuffle`), merged into `main` through a pull request with CI green.
- Tag a release at the end of every milestone (`v0.1.0`, `v0.2.0`, …).
- **After v1.0:** milestones v1.1–v1.4 are **internal**. At the end of each: `version: 1.x.0+N` in `pubspec.yaml` and `app_info.dart`, a quick test on Linux and Android, and a git tag `v1.x.0` **without** a GitHub Release. The full test on the 3 platforms and the only public Release are done for `v2.0.0`.

---

## Phase 0 — Preparation

**Goal:** accounts, tools and an empty, well-configured repository.

1. **Spotify developer app**
   - Create an app in the Spotify Developer Dashboard (your account must have Premium).
   - Add redirect URIs: a loopback URI for desktop (e.g. `http://127.0.0.1:43821/callback`) and a custom scheme for Android (e.g. `musicprogram://callback`).
   - Add your own account as an authorized user.
2. **ListenBrainz token** — create a free ListenBrainz account and copy the user token (since v0.8; until then a Last.fm API key, which needs a Pro account since 2026-12-01).
3. **Development environment**
   - Flutter SDK (stable) on your machine; run `flutter doctor`.
   - Linux desktop build dependencies; Android SDK + a physical device with the Spotify app.
   - Windows: Visual Studio Build Tools (on a Windows machine or VM) for later testing.
4. **Repository**
   - Create `music_program` on GitHub (Juan-Alexis-Dev). Choose a license (MIT recommended).
   - `flutter create` with platforms `android,linux,windows`.
   - Add `.gitignore` entries for `config.json`.
   - Copy `docs/requirements.md`, `docs/architecture.md`, `docs/roadmap.md` into the repo.
   - First README: one-paragraph description, "work in progress" badge, links to the docs.
5. **Project management**
   - GitHub Project board (To do / In progress / Done).
   - Create milestones v0.0 → v1.0 and the issues listed below.
6. **CI**
   - `.github/workflows/ci.yaml` running `flutter analyze` and `flutter test`.
   - `analysis_options.yaml` with `flutter_lints`.

**Definition of done:** the empty app builds on Linux and Android; CI passes; board and issues exist.

---

## v0.0a — Technical spike: login + playback

**Goal:** prove the riskiest part works on all 3 platforms before building anything else. Code lives in a throwaway branch `spike/playback`.

1. PKCE login on Linux with a loopback redirect; print the access token.
2. Same login on Android with the custom scheme.
3. Read the main playlist (`GET /playlists/{id}/items`) and print 20 tracks.
4. Desktop: list devices and start playback of a playlist URI on the Spotify desktop app.
5. Android: connect `spotify_sdk` App Remote and play the same playlist; read player state.
6. Create a private playlist, write 150 track URIs in chunks, and play it in order with shuffle off.
7. Repeat steps 1, 3 and 4 on Windows.
8. Write down findings in `docs/spikes/playback.md` (what worked, package versions, problems).

**Definition of done:** login + read + play works on Linux, Android and Windows, or the blockers are documented with a workaround.

## v0.0b — Lyrics spike (go/no-go)

1. `tool/lyrics_coverage.dart`: reads the main playlist, queries LRCLIB per track, reports % with synced lyrics.
2. Minimal screen in the spike branch: shows lyrics and highlights the current line using the player position (Android push, desktop polling + timer).
3. Decide: **≥ 70 % synced and highlight in sync → GO**, otherwise drop FR-13. Record the result in the decision log of `requirements.md`.

**Definition of done:** documented GO/NO-GO.

---

## v0.1 — Foundation

**Goal:** real app skeleton with login, onboarding, sync and a playlist screen.

1. Create the folder structure from `architecture.md` (empty files where needed).
2. `domain/result.dart` and the base models (`Track`, `Artist`, `PlaylistSummary`, `Palette`).
3. `app/config.dart` with `--dart-define-from-file`; `config.example.json`.
4. Theme system: `preset_palettes.dart`, `app_theme.dart` (dark `ColorScheme.fromSeed`); default green.
5. `router.dart` + `adaptive_shell.dart`: 5 tabs, bottom bar on phone, navigation rail on desktop; placeholder screens.
6. drift database: tables from the architecture; first migration.
7. `SpotifyAuthService`, `SpotifyHttpClient` (auth, refresh, 429 backoff), `SecureStorageService`, `AuthRepository`.
8. Onboarding: login → choose main playlist → Home playlists option → palette.
9. `SpotifyApiService` (playlist + items + artists) and `LibraryRepository.syncIfChanged()` with `snapshot_id`.
10. `PlaylistScreen` showing the main playlist from the DB (header, track list, action row with disabled buttons).
11. Home screen: Main and Liked cards, "Your playlists" grid.
12. Tests: models, sync logic with mocked service.

**Definition of done:** a fresh install logs in, syncs the main playlist and shows it; re-opening the app only re-syncs if the playlist changed.

---

## v0.2 — Filters, sorting and playlist creation

1. `FilterCriteria`, `SortOption` models.
2. `FilterEngine` + tests (OR within type, AND across types).
3. `SortEngine` + tests.
4. `FacetCounter` + tests (values ordered by frequency).
5. `PlaybackService` interface + both implementations (from the spike) + `PlaybackRepository.playList()`.
6. `PlaylistRepository`: playback playlist write, create permanent playlist.
7. Filter sheet + Sort menu in `PlaylistScreen`.
8. `PlaylistNameGenerator` + tests.
9. Preview screen: name, cover mosaic, removable tracks, Temporary / Permanent.
10. Permanent playlists appear in Home.

**Definition of done:** the user filters by several criteria, sorts, previews and creates a temporary or permanent playlist that plays in Spotify.

---

## v0.3 — Like levels, weighted shuffle and player

1. `LikeLevel` model + `LevelsRepository` (default 1, delete on removal).
2. `WeightedShuffle` + extensive tests (copies = level, ≥1 gap, spacing, short lists, seeded random).
3. `PlaybackRepository.playShuffled()` + round regeneration.
4. Shuffle button in `PlaylistScreen`.
5. `PlayerViewModel` (app-wide) + `MiniPlayer` in the shell.
6. Now Playing screen: context, track, cover with Spotify link, controls, `LevelStars`.
7. Disabled stars + "Add to main playlist" for tracks not in the main playlist.
8. Liked page: levels 2–5, level filter bar.
9. Set the level from track lists without playing (long press / "More options" → level sheet) + "★N" badge next to the duration (FR-3.3, FR-3.4).
10. Device selector (play on PC from phone).
11. Test v0.3 on Android, Linux and Windows (`docs/testing/v0.3.md`).

**Definition of done:** levels can be set from Now Playing and from any track list; shuffle respects levels and spacing; Liked page filters by level; mini-player works on phone and desktop.

---

## v0.4 — Genres and Artists

1. `LastFmService` (artist tags) and `MusicBrainzService`.
2. `GenreRepository.enrichMissing()` (Spotify → Last.fm → MusicBrainz), cached.
3. Browse screen (shared) with search bar and symmetric grid (name, count, cover mosaic).
4. Genres tab and Artists tab using the Browse screen.
5. Opening a card → `PlaylistScreen` for that virtual playlist ("Add music" hidden).
6. Verify that adding/removing a track in Spotify updates the virtual playlists after sync.

**Definition of done:** every track appears under its genres and artists; tracks without Spotify genres get them from Last.fm/MusicBrainz.

---

## v0.5 — Search and adding music

1. `SearchRepository` (Spotify search, "already in main" flag).
2. Search bar in Search & Discover; result list with "Add" button.
3. "Add music" in permanent playlists (adds to the playlist and to main).
4. Sync after adding; new track shows level 1 and appears in its virtual playlists.

**Definition of done:** a searched track can be added and immediately appears in the main playlist, its genre and artist playlists.

---

## v0.6 — Discover

1. `LastFmService`: top tracks (artist/tag), similar artists/tracks/tags, charts.
2. `DiscoverRepository` + Last.fm → Spotify matching + exclusion of owned tracks (tests with mocks).
3. Mode 1: New music from your artists.
4. Mode 2: New music from your genres.
5. Mode 3: Music you could like.
6. Mode 4: Music to try (outside your taste).
7. Own parameters: autocomplete chips input → modes 1/2 with chosen values.
8. All modes end in the Preview screen; Permanent creates only the playlist.

Fixes found while testing: random seeds per run (FR-10.8); no duplicate "Add to main" (FR-2.7); rate limits: timeouts, no long `Retry-After` waits, 40-search cap, session cache, partial results (FR-10.11, NFR-10).

**Definition of done:** each card returns a reasonable list of tracks the user does not have, and it can be played or saved.

---

## v0.6.1 — API budget

**Goal:** normal use stays well below Spotify's Development Mode quota (C-9, NFR-3). Found in v0.6 testing: Discover got `429 QUOTA_EXCEEDED`.

1. Request counter per endpoint in debug builds; log a summary every 5 minutes (NFR-9). Write down a baseline before the next steps.
2. Adaptive desktop polling: 10 s playing, 30 s paused or no device, stopped in background; extra poll after commands and at the end of the track; Lyrics without extra polling (FR-11.4, FR-13.3).
3. Add to main: insert the track locally and store the `snapshot_id` from Spotify's response, without downloading the whole playlist (FR-2.6).
4. Discover: persistent match cache in drift (30 days) + 60 s cooldown per mode with the time left on the card (FR-10.9, FR-10.10).
5. Search: minimum 2 characters, 600 ms debounce, cache of the last 20 queries for 10 minutes (FR-9.6).
6. Measure again with the counter and test v0.6.1 on Android, Linux and Windows (`docs/testing/v0.6.1.md`).

**Definition of done:** with the counter, one hour of listening on desktop ≤ ~360 calls (≈ 0 in background), Add to main ≤ 2, a Discover run ≤ 40 and a repeated run far fewer; no `429` during the manual test.

---

## v0.7 — About, lyrics, palettes and levels file

1. About sheet (Last.fm `track.getInfo` / `artist.getInfo`, fallback metadata).
2. *(GO in v0.0b)* `LrcParser` + `LyricsSync` + `Lyrics` model + tests.
3. `LrcLibService` + `LyricsRepository` (cache in `lyrics_cache`, misses cached too) + tests.
4. Lyrics screen: highlight and auto-scroll, LRCLIB credit, Settings toggle. Follows FR-13.3: no extra polling.
5. `FileService` (pick/save JSON files with `file_picker`), shared by palettes and levels.
6. `PaletteValidator` + tests; import/export palette JSON in Settings.
7. `LevelsBackup` model + `LevelsBackupCodec` (encode/decode/validate the levels file) + tests (FR-3.5).
8. `LevelsRepository.exportBackup()` / `importBackup()` (replace levels, skip tracks not in main) + `PlaylistRepository` import of permanent playlists that still exist in Spotify + tests.
9. Settings → Like levels: **Export** and **Import** with a summary dialog before applying.
10. Settings screen complete: account, main playlist, Home option, manual sync, like levels, palettes, lyrics, attributions.
11. Test v0.7 on Android, Linux and Windows (`docs/testing/v0.7.md`).

Fix found while testing: slider and lyrics lagged after pause/seek (stale poll right after a command) → optimistic play/pause/seek + delayed confirmation poll.

**Definition of done:** all requirements in `requirements.md` are implemented (or explicitly dropped); levels exported on one device and imported on another give the same Liked page and stars.

---

## v0.8 — Playback and fixes

**Goal:** fix the playback problems found after v0.7 and add the missing track actions, before the v1.0 polish. Issues created with `tool/create_v0.8_issues.sh` (milestone `v0.8`).

1. Play and Shuffle start the right list: Shuffle writes the new round to the playback playlist and plays it at once; Play follows the order on screen (current sort); a new tap replaces the previous one.
2. Tap a track in any list → it starts playing; the tracks after it (screen order) are the queue.
3. Android: Now Playing and the mini-player resync after the app comes back from the background (reconnect App Remote, read the state once).
4. Track options sheet: **Add to queue** (Spotify queue; `POST /me/player/queue` on desktop, App Remote on Android).
5. Track options sheet: **Remove from playlist** (permanent playlist, or the main playlist with confirmation — deletes the level, FR-2.4); local copy updated without a full download.
6. Default cover for the playback playlist (`PUT /playlists/{id}/images`, scope `ugc-image-upload`, uploaded once).
7. Discover own parameters: artists and genres outside the library (MusicBrainz artist search and genre list), with debounce and cache.
8. Test v0.8 on Android, Linux and Windows (`docs/testing/v0.8.md`).
9. Docs updated after v0.8 (requirements, architecture, roadmap, project status).

Fixes found while testing: Android also resyncs when the app opens and detects when Spotify is closed; **Last.fm needs a Pro account for its API since 2026-12-01** → replaced by MusicBrainz, ListenBrainz (free user token, `LISTENBRAINZ_TOKEN`) and Wikipedia behind a `MusicDataSource` interface (C-12); biographies also from Spanish Wikipedia and by title when MusicBrainz has no Wikidata link.

**Status:** ✅ done on 2026-12-02, tag `v0.8.0`.

**Definition of done:** Play, Shuffle and tapping a track always play the expected list and order; Android stays in sync after background; tracks can be queued and removed from the options sheet; the playback playlist has its cover; Discover accepts any artist or genre; no increase in API calls (NFR-3).

---

## v1.0 — Polish and release

Issues created with `tool/create_v1.0_issues.sh` (milestone `v1.0`).

1. Bug-fix pass on Android, Linux and Windows.
2. Error and empty states everywhere (no device, no network, 429, empty playlist, invalid ListenBrainz token, expired session).
3. Performance check: filters/shuffle < 200 ms with 2,000 tracks; API budget (NFR-3) checked with the request counter.
4. Accessibility pass: text sizes, contrast, tooltips on icon buttons.
5. App name, logo and icons (Q-3).
6. README final: description, screenshots/GIFs, features, architecture summary, setup guide (Spotify app, redirect URIs, Premium, 5-user limit, shared API quota, free ListenBrainz token, `config.json` + `config.example.json`), palette and levels file formats, attributions (Spotify, MusicBrainz, ListenBrainz, Wikipedia, LRCLIB), license.
7. Build artifacts: Android APK, Linux bundle (tar.gz or AppImage), Windows zip.
8. Test v1.0 on Android, Linux and Windows with the release builds (`docs/testing/v1.0.md`).
9. GitHub Release `v1.0.0` with artifacts and changelog.
10. Pin the repository on your GitHub profile and add it to LinkedIn/CV.

**Status:** ✅ done, tag `v1.0.0` and public GitHub Release.

**Definition of done:** a public release that another Premium user can install and configure by following the README.

---

## v1.1 — Covers and playback *(internal)*

**Goal:** quick wins that users notice every day. Issues created with `tool/create_v2.0_issues.sh` (milestones `v1.1`–`v1.4` and `v2.0`).

1. v2.0 scope in roadmap and decision log (this update).
2. Technical debt: rename `*_check.dart` tests to `*_test.dart`, rename `TrackAbout.lastFmUrl`, decide on `LastFmService`.
3. Cover images: image closest to 300 px for lists, disk cache, decode at the size shown (NFR-11). Root cause found: the DTOs take `images.first`, which is Spotify's largest (640×640), and `CoverImage` uses `Image.network` with no disk cache.
4. Now playing highlight in the playlist view (FR-11.11).
5. Queue view: from the saved round, follows playback, recalculated when the app opens; optional sync with Spotify's queue (FR-18).
6. Shuffle modes: normal and by levels (FR-4.8; smart comes in v1.3).
7. Saved sort per playlist (FR-5.6).
8. Search in the filter panel (FR-5.7).

**Definition of done:** covers show without gaps on Android while scrolling fast and are not downloaded again on a second launch; the queue matches the next 5 tracks and stays right after closing the app for 3 tracks; normal shuffle plays each track once; each playlist's sort survives a restart; tag `v1.1.0`.

**Status:** ✅ done (merged into `main`).

---

## v1.2 — Languages, light mode and Home *(internal)*

**Goal:** a translated app with light and dark mode, then a new Home built on top of both.

1. Language infrastructure (`flutter_localizations`, `gen-l10n`, ARB files) and selector in Settings; Onboarding, Home, Playlist, mini-player and Now Playing translated (FR-20).
2. Translate the remaining screens, errors and empty states; test that both ARB files have the same keys (NFR-12).
3. Light, dark and system mode (FR-15.1, FR-15.3); AA contrast in both modes for the bundled palettes.
4. New Home: current track header, quick shuffle actions, main playlist summary with top genres and artists, recent subplaylists.

**Definition of done:** no English text with the app in Spanish; every screen reads well in light and dark with every bundled palette; new Home screenshots in both modes; tag `v1.2.0`.

**Status:** ✅ done (merged into `main`).

---

## v1.3 — Smart playlists and library *(internal)*

**Goal:** playlists that keep themselves up to date, Liked Songs as main, and a shuffle that suggests new music.

1. Smart playlists: `criteria`, `autoUpdate` and `lastEvaluatedAt` columns in `app_playlists` (new `schemaVersion`, migration and migration test); levels file version 2 (FR-17.1, FR-17.6, FR-8.3).
2. Add new matching tracks after sync and after genre enrichment (FR-17.2–17.5).
3. Liked Songs as one more main playlist option (FR-16).
4. Smart shuffle with Discover suggestions (FR-19).

**Definition of done:** a new track by an artist of a smart playlist appears in it after the next sync; a track removed by hand does not come back; filters, levels, shuffle, add and remove work with Liked Songs as main and a normal playlist still works as in v1.0; a smart round has marked suggestions that can be saved or dismissed; tag `v1.3.0`.

**Status:** ✅ done (merged into `main`).

---

## v1.4 — Android extras *(internal)*

**Goal:** see and change the level without opening the app.

1. Home screen widget with the stars of the current track (FR-21).
2. Notification with level actions, visible on the lock screen (FR-22).
3. Update check against GitHub Releases (FR-23).

**Definition of done:** on the Honor phone the widget shows the right stars after a track change with the app in the background; the level can be changed from the lock screen and the app shows it; a 1.0.0 build reports that a newer version exists; tag `v1.4.0`.

**Status:** ✅ done (merged into `main`).

---

## v2.0 — Public release

1. Test v1.1–v1.4 on Android, Linux and Windows with release builds (`docs/testing/v2.0.md`), including the update from 1.0.0 to 2.0.0 on Android **without uninstalling** (same signing key; the drift migration keeps levels and playlists), and the API budget with the request counter.
2. Docs (`requirements.md`, `architecture.md`, `roadmap.md`, `project-status.md`), README with new screenshots, `version: 2.0.0+N`, tag `v2.0.0` and GitHub Release with APK, Linux bundle, Windows zip and one changelog for v1.1–v1.4 (mention the logout/login for the new scope).

Added during v2.0 testing, from user feedback: four shuffle modes (smart without levels too), playlist covers from the device and a Liked page cover (FR-24), app background (FR-15.7), visible progress while a smart shuffle or Discover mode starts, and smart shuffle suggestions only from the list on screen.

**Definition of done:** a public `v2.0.0` Release that a v1.0 user can install over the old version without losing levels or playlists.

**Status:** ✅ tested on Android, Linux and Windows with the release packages, including the update from 1.0.0 (`docs/testing/v2.0.md`); API budget still to measure. Release notes: `docs/release-notes/v2.0.0.md`. Next: publish the `v2.0.0` draft Release.

---

## After v2.0 (ideas, not committed)

- **Automatic** cross-device sync of levels (e.g. one private Spotify playlist per level, or a backend).
- Riverpod migration.
- Word-level lyric highlight.
