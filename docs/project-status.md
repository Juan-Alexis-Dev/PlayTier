# PlayTier — Project status (handoff for new chats)

> Last updated: 2026-12-02. Read this together with `docs/requirements.md`, `docs/architecture.md` and `docs/roadmap.md`.

## 1. What it is

**PlayTier** (working name "Music Program") is a Flutter companion app for Spotify (Android, Linux, Windows) for people who keep all their music in one "main playlist": filters, virtual genre/artist playlists, like levels 1–5 and a weighted shuffle written to a private playback playlist. The app does not play audio; it controls the official Spotify app. Spotify Premium required.

- Repo: `github.com/Juan-Alexis-Dev/PlayTier` (public). Package: `com.juanalexisdev.playtier`. Dart package name: `playtier`.
- Spotify developer app name: PlayTier (Development Mode; users must be added in User Management).
- Author develops on Linux (ASUS TUF F16), tests Android on a Honor phone (`MTN-NX3`, device id `AAPHVB6310001911`) and Windows on a separate PC.
- Flutter **3.50.1** (Dart 3.14.0), pinned in CI. Android Gradle Plugin **9.1.1**, Gradle 9.3.1.

## 2. Progress

| Milestone | Status |
|---|---|
| Phase 0 — Preparation | ✅ |
| v0.0a — Spike login + playback | ✅ `docs/spikes/playback.md` |
| v0.0b — Lyrics spike | ✅ **GO** (98 % synced on LRCLIB) |
| v0.1 — Foundation | ✅ `v0.1.0` |
| v0.2 — Filters, sorting and playlist creation | ✅ `v0.2.0` |
| v0.3 — Like levels, weighted shuffle and player | ✅ `v0.3.0` |
| v0.4 — Genres and Artists | ✅ |
| v0.5 — Search and adding music | ✅ |
| v0.6 — Discover | ✅ |
| v0.6.1 — API budget | ✅ |
| v0.7 — About, lyrics, palettes and levels file | ✅ `docs/testing/v0.7.md` |
| v0.8 — Playback and fixes | ✅ `docs/testing/v0.8.md`, tag `v0.8.0`. Closing issue: #187 (this docs update). |
| v1.0 — Polish and release | ⏭️ **Next.** Issues #188–#197, created with `tool/create_v1.0_issues.sh`. |

### v1.0 issues (in order)

1. FIX: pasada de bugs en Android, Linux y Windows
2. FEAT: estados de error y vacíos en todas las pantallas
3. PERF: filtros y shuffle en menos de 200 ms con 2,000 canciones y presupuesto de API
4. FEAT: accesibilidad (tamaños de texto, contraste y tooltips)
5. FEAT: nombre final, logo e íconos de la app (Q-3)
6. DOCS: README final con guía de configuración
7. FEAT: builds de Android (APK), Linux (tar.gz o AppImage) y Windows (zip)
8. TEST: probar la v1.0 en Android, Linux y Windows
9. DOCS: GitHub Release v1.0.0 con builds y changelog
10. DOCS: fijar el repositorio en GitHub y agregarlo a LinkedIn y al CV

## 3. What changed in v0.8

- **Playback** (`PlaybackRepository`): `playList`, `playTracks` (writes the visible list) and `playShuffled` run one at a time; a new request makes the running one stale (it returns `Ok` without playing). `_startChecked` watches the player for the expected first track and starts the playback playlist again (≤ 2 times, `startTimeout` 4 s) because Spotify sometimes plays its old content. The shuffle session listens before playing. Desktop: confirmation poll after `commandSettleDelay`. Android: shuffle off before and after `skipToIndex`.
- **Tap a track**: `PlaylistViewModel.playFrom(index)` → `playTracks(tracks.sublist(index))` (always the playback playlist: list indexes do not match Spotify positions).
- **Android resync**: `AppRemotePlaybackService.resync()` on start (after login, post-frame) and on resume; quiet connect (10 s, never the consent screen); `subscribeConnectionStatus` → emits `null` when Spotify closes; `disconnect()` before reconnecting a dead connection.
- **Track options sheet** (`TrackOptionsSheet`, replaced `LevelSheet`): `SetLevelOption`, `AddToQueueOption`, `RemoveOption`. Queue: `POST /me/player/queue` / App Remote `queue`; queued tracks do not end a shuffle session. Remove: `DELETE /playlists/{id}/items` (main with confirmation → `LibraryRepository.removeFromMain` keeps the new snapshot; permanent/own playlists → `PlaylistRepository.removeTrack`).
- **Playback cover**: `PlaybackCoverRepository` + `CoverEncoder` (`image` package): default asset `assets/images/playback_cover.png` or a JPEG/PNG imported in Settings → Playback cover; uploaded once per playlist/cover (`PUT /playlists/{id}/images`, scope `ugc-image-upload`).
- **Music data** (Last.fm needs Pro since 2026-12-01): `MusicDataSource` interface; `OpenMusicService` = MusicBrainz (artist ids/search, genres, genre list, Wikidata links) + ListenBrainz (top recordings, `lb-radio/tags`, `lb-radio/artist`, metadata, sitewide stats; token) + Wikipedia (EN then ES; via Wikidata, else by title if the article is about music). `LastFmService` still implements the interface but is not used.
- **Own parameters**: `DiscoverParameterRepository` (artist search cached 20 queries × 10 min, genre list once) + `DiscoverViewModel.searchSuggestions` (600 ms debounce; library first; typed text as genre unless it is a suggested artist).

## 4. Known issues and gotchas

- **`config.json`** (git-ignored, copy it to Windows too): Spotify keys + **`LISTENBRAINZ_TOKEN`** (free, listenbrainz.org/settings). Without it Discover shows how to add it; own parameter suggestions still work. `LASTFM_API_KEY` is no longer used.
- After v0.8 every device needs **one logout/login** for the `ugc-image-upload` scope (cover upload); without it Settings says so.
- **MusicBrainz**: 1 request/s (queued) → the first Discover run takes ~10–15 s; artist ids cached for the session. The MusicBrainz **website** may show "Verifying your browser" (anti-bot; Brave Shields can block it) — not an app issue.
- **ListenBrainz** answers 401 without a token on the endpoints Discover uses.
- **Pasting files**: several times a file was pasted into the wrong path or on top of old content (`playlist_screen.dart` ↔ `playlist_view_model.dart`, `search_view_model.dart` ↔ `discover_view_model.dart`, a duplicated `open_music_service.dart`). Always Ctrl+A + Supr before pasting, save, and check with `grep -n "^class "` and `wc -l`.
- drift tests with `NativeDatabase.memory()`; older ones are still named `*_check.dart`. drift streams follow foreign-key cascades (generated `streamUpdateRules`).
- **mocktail + named parameters:** Dart passes every named parameter (with defaults) to a mock, so after adding a named parameter all `when`/`verify` of that method must include it when the value differs from the default.
- **`RepeatMode` clash:** Flutter 3.50 exports its own `RepeatMode` through `material_ui`; use `hide RepeatMode`.
- `setState` must not return a `Future`: use a block body.
- In bottom sheets, close with `if (!mounted) return; Navigator.of(context).maybePop();` and block repeated taps.
- `test/widget_test.dart` pumps the shell starting on Settings: it must provide a `PlayerViewModel` and a `PlaybackCoverRepository` (mocks).
- HTTP bodies from external APIs: decode with `utf8.decode(response.bodyBytes)` (a missing charset makes `body` Latin-1).
- **Spotify Feb 2026 Dev Mode API**: `/playlists/{id}/items` (`items[].item`); `GET /artists/{id}` one by one; only the user's own playlists return items; create playlists with `POST /me/playlists`.
- Linux: `url_launcher` crashes (Wayland error 71) if called before `runApp`. Wayland reports a minimized window only as "not focused".
- Windows: run `git restore linux/flutter windows/flutter pubspec.lock` before switching branches; commit only from Linux. If "Building native assets failed" (sqlite3 hook), close any running `playtier.exe` and/or delete `build\windows`.
- Honor: set Spotify and PlayTier battery launch to "manage manually", or Spotify freezes in background.
- build_runner: `dart run build_runner build` (no `--delete-conflicting-outputs`).

## 5. Spike findings to reuse

- Redirect URIs: desktop `http://127.0.0.1:43821/callback`, Android `playtier://callback`, App Remote `playtier://app-remote`.
- Lyrics: LRCLIB `/api/get` with `/api/search` fallback; User-Agent required.
- Idea pending: let the user enter their own Spotify Client ID in the app.

## 6. Working conventions

- Language: chat in **Spanish**; code, comments and docs in **English**; issue titles in Spanish.
- Step-by-step guidance; user shares terminal output/screenshots. Minimal, modular solutions.
- Answers for each issue: what the changes do → branch → destination path of each file → how to test → how to commit/push → the files (download cards).
- Imports: **`package:material_ui/material_ui.dart`** (never `package:flutter/material.dart`).
- Private named constructor params (`required this._repo`) are used (Dart 3.14); lint `prefer_initializing_formals` is on.
- Commit messages: `<TYPE>: change` (FEAT, FIX, DOCS, STYLE, REFACTOR, PERF, TEST), Spanish descriptions, `Closes #<issue>`.
- Git flow: merge the previous PR first, then `git checkout main && git pull origin main && git checkout -b <type>/<name>`; one branch per issue; PR with CI green; tag at the end of each milestone; never push to `main`.
- Deliver complete files with their destination path; paste with Ctrl+A to replace the whole file.
