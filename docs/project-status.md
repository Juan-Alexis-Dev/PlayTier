# PlayTier — Project status (handoff for new chats)

> Last updated: 2026-12-13. Read this together with `docs/requirements.md`, `docs/architecture.md` and `docs/roadmap.md`.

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
| v1.0 — Polish and release | ✅ `v1.0.0`, public GitHub Release, `docs/testing/v1.0.md` |
| v1.1 — Covers and playback *(internal)* | ✅ |
| v1.2 — Languages, light mode and Home *(internal)* | ✅ |
| v1.3 — Smart playlists and library *(internal)* | ✅ |
| v1.4 — Android extras *(internal)* | ✅ |
| v2.0 — Public release | ⏭️ **Draft Release `v2.0.0`** with the 6 packages; tested on the 3 systems (`docs/testing/v2.0.md`). Left: publish it (paste `docs/release-notes/v2.0.0.md`), then measure the API budget. |

## 3. What changed in v1.1–v2.0

- **v1.1:** covers closest to 300 px with a disk cache (`CoverCache`, `cached_network_image`); playing song highlighted; queue view saved in the database (`PlayQueueRepository`); shuffle modes; saved sort per playlist; search in the filter panel.
- **v1.2:** `gen-l10n` (ARB files in `lib/l10n/`, generated `app_localizations*.dart` committed; `context.l10n` in widgets, `AppText.current` in ViewModels and repositories); light/dark/system mode; new Home; skeletons.
- **v1.3:** smart playlists (schema v4: `criteria`, `autoUpdate`, `lastEvaluatedAt`; `SmartPlaylistRepository` + planner); Liked Songs as main (`LibrarySource`, `MainPlaylist.likedSongsId = 'liked'`, scopes `user-library-read/modify`); smart shuffle (`ShuffleSuggestionsRepository` → `DiscoverRepository.similarTo`, 60 s between searches).
- **v1.4:** Android widget (`home_widget`, Kotlin `LevelWidgetProvider`, `LevelWidgetRepository.current` = shared "current track + level"); level notification (Kotlin `LevelNotification` + method channel `playtier/level_notification`, off by default, POST_NOTIFICATIONS); update check (`UpdateRepository` + `GitHubReleaseService`, `AppInfo.version` must equal `pubspec.yaml`, checked by `test/app/app_info_test.dart`).
- **During v2.0 testing:** 4 shuffle modes (`ShuffleMode.smartSimple`; `smart` = smart by levels); playlist covers (`PlaylistCoverRepository`, FR-24) and Liked page cover; app background (`AppBackgroundRepository`, FR-15.7); App Remote covers (`spotify:image:<id>` → `https://i.scdn.co/image/<id>`); progress while a smart shuffle or Discover starts; suggestions only from the list's artists.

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
- **Release builds:** run `flutter clean` first. A previous `flutter run` leaves `kernel_blob.bin` (~114 MB) in `build/flutter_assets`, which ended up in the Linux bundle (46 MB tar.gz instead of ~13 MB).
- **AppImage:** `appimagetool` is in `~/.local/bin`, which is not in the zsh `PATH`: use `APPIMAGETOOL=~/.local/bin/appimagetool tool/build_release.sh linux` (or add it to `PATH`). Needs `libfuse2t64`.
- **Windows copy of the repo:** after the history rewrite (author fix, force-push), it was reset with `git reset --hard origin/main` (old history kept in branch `respaldo-windows-viejo`). Use Windows only to build and test.
- **Changes are delivered as `.diff` files** (`git apply --3way`); the user commits and pushes. Commit (or stash) before applying, or it fails with "no concuerda con el índice".
- **Updates keep data:** Android app data (same release key, higher `+N`); Linux/Windows `playtier.sqlite` in Documents and the keys in the keyring / Credential Manager.

## 5. Spike findings to reuse

- Redirect URIs: desktop `http://127.0.0.1:43821/callback`, Android `playtier://callback`, App Remote `playtier://app-remote`.
- Lyrics: LRCLIB `/api/get` with `/api/search` fallback; User-Agent required.
- Idea pending: let the user enter their own Spotify Client ID in the app.

## 6. Working conventions

- Language: chat in **Spanish**; code, comments and docs in **English**; issue titles in Spanish.
- Step-by-step guidance; user shares terminal output/screenshots. Minimal, modular solutions.
- Answers for each issue: branch → apply → regenerate/check → manual tests → commit/push, then what/why, files and limitations.
- Imports: **`package:material_ui/material_ui.dart`** (never `package:flutter/material.dart`).
- Private named constructor params (`required this._repo`) are used (Dart 3.14); lint `prefer_initializing_formals` is on.
- Commit messages: `<TYPE>: change` (FEAT, FIX, DOCS, STYLE, REFACTOR, PERF, TEST), Spanish descriptions, `Closes #<issue>`.
- Git flow: merge the previous PR first, then `git checkout main && git pull origin main && git checkout -b <type>/<name>`; one branch per issue; PR with CI green; tag at the end of each milestone; never push to `main`.
- Deliver changes as a `.diff` (`git diff --full-index`, no author) applied with `git apply --3way`; complete files only as a fallback for conflicts.
