<p align="center">
  <img src="assets/icon/logo.svg" alt="PlayTier logo" width="120">
</p>

<h1 align="center">PlayTier</h1>

<p align="center">
  <b>Your favorite songs play more.</b><br>
  A Spotify companion for people who keep all their music in one playlist.
</p>

<p align="center">
  <a href="https://github.com/Juan-Alexis-Dev/PlayTier/actions/workflows/ci.yaml"><img src="https://github.com/Juan-Alexis-Dev/PlayTier/actions/workflows/ci.yaml/badge.svg" alt="CI"></a>
  <a href="https://github.com/Juan-Alexis-Dev/PlayTier/releases/latest"><img src="https://img.shields.io/github/v/release/Juan-Alexis-Dev/PlayTier" alt="Latest release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/platforms-Android%20%7C%20Linux%20%7C%20Windows-informational" alt="Android, Linux, Windows">
  <img src="https://img.shields.io/badge/Flutter-3.50.1-02569B?logo=flutter" alt="Flutter 3.50.1">
</p>

PlayTier works on top of the official Spotify app (Android, Linux, Windows). Keep every song in a single **main playlist**, give each song a **like level from 1 to 5**, and PlayTier builds genre and artist playlists, filters and sorts in milliseconds, and plays a **weighted shuffle** where a level-5 song comes up five times as often as a level-1 song, never twice in a row.

**New in 2.0:** Spanish and English, light mode, a new Home, smart playlists that add new songs by themselves, Liked Songs as the main playlist, a smart shuffle that suggests new music, playlist covers and an app background, and on Android a home screen widget and a notification to rate songs from the lock screen. [Download it](https://github.com/Juan-Alexis-Dev/PlayTier/releases/latest) · [What changed](CHANGELOG.md).

<table align="center">
  <tr>
    <td align="center" width="20%">
      <img src="docs/screenshots/home.png" alt="Home" width="160"><br>
      <b>Home</b><br><sub>Now playing, quick shuffle, your music</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/playlist.png" alt="Playlist" width="160"><br>
      <b>Playlist</b><br><sub>Play, 4 shuffle modes, sort and filter</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/now_playing.png" alt="Now Playing" width="160"><br>
      <b>Now Playing</b><br><sub>Like levels with stars</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/queue.png" alt="Queue with smart shuffle suggestions" width="160"><br>
      <b>Smart shuffle</b><br><sub>Suggestions in the queue</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/discover.png" alt="Discover" width="160"><br>
      <b>Discover</b><br><sub>New music for you</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="20%">
      <img src="docs/screenshots/home_light.png" alt="Home in light mode, in Spanish" width="160"><br>
      <b>Light mode</b><br><sub>Every palette, in Spanish or English</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/smart_playlist.png" alt="Saving a smart playlist" width="160"><br>
      <b>Smart playlists</b><br><sub>New songs added by themselves</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/background.png" alt="App background and playlist cover" width="160"><br>
      <b>Your look</b><br><sub>Background and covers</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/widget.png" alt="Android home screen widget" width="160"><br>
      <b>Widget</b><br><sub>Song and stars (Android)</sub>
    </td>
    <td align="center" width="20%">
      <img src="docs/screenshots/notification.png" alt="Level notification on the lock screen" width="160"><br>
      <b>Notification</b><br><sub>Rate from the lock screen</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/screenshots/desktop.png" alt="PlayTier on Linux" width="90%"><br>
  <sub>Desktop (Linux): navigation rail, new Home and mini-player</sub>
</p>

## Contents

- [Features](#features)
- [How it works](#how-it-works)
- [Requirements](#requirements)
- [Setup guide](#setup-guide)
- [Using PlayTier](#using-playtier)
- [File formats](#file-formats)
- [Architecture](#architecture)
- [Development](#development)
- [Limits and known issues](#limits-and-known-issues)
- [Attributions](#attributions)
- [License](#license)

## Features

- **Like levels (1–5).** Rate songs from Now Playing or from any list. Every song starts at level 1; the **Liked** page shows levels 2–5 with a level filter.
- **Weighted shuffle.** In one round each song plays as many times as its level, with at least one other song between copies and copies spread as far apart as possible. When a round ends, a new one starts. Four modes: **Shuffle** (every song once), **Shuffle by levels**, and their **smart** versions, which add about one new song every four, like the list on screen (artists and genres, filters included), with **Save to main playlist** and **Not interested**.
- **Queue.** See what comes next, jump to any song; the playing song is highlighted in every list.
- **Virtual playlists.** Genre and artist playlists built automatically from the main playlist, always in sync with it.
- **Filters and sorting.** Genre, artist, album, like level, release year and date added, combined (same type → OR, different types → AND). Sort by date added, title, artist, album, duration or level. Under 200 ms with 2,000 songs.
- **New playlists in seconds.** Turn any filtered list into a temporary playlist (just play it) or a permanent one saved in Spotify, with a preview to rename it and remove songs first.
- **Smart playlists.** A permanent playlist made from filters can **add new songs automatically**: after each sync, new songs of the main playlist that match its filters are added.
- **Liked Songs as main.** Use your Spotify "Liked Songs" instead of a playlist as the main playlist.
- **Covers.** Change the cover of your playlists in Spotify with an image from your device; the Liked page can have its own cover.
- **Search and add music.** Spotify search with an "already in your main playlist" mark; "Add music" adds to a playlist and to the main playlist at once.
- **Discover.** New music from your artists, from your genres, music you could like and music outside your usual taste, or from any artist or genre you type. Songs you already have are left out.
- **Player.** Mini-player, Now Playing with stars, device picker, queue, song info (biography from Wikipedia) and **synced lyrics** (LRCLIB).
- **Your look.** Five palettes in light, dark or system mode, palettes you can import and export as JSON, and an optional background image.
- **Español and English.** Follows the device or the language chosen in Settings.
- **Android extras.** A home screen widget with the song playing and its stars, and a notification to raise or lower the level, also on the lock screen.
- **New-version notice.** Settings → About tells you when a newer Release is out (once a day; can be turned off).
- **Levels file.** Export your levels and permanent playlists and import them on another device.
- **Accessible.** Large system font sizes, labeled buttons and contrast-checked palettes.

## How it works

```
 Spotify account                         PlayTier (this app)
┌─────────────────────────┐      ┌────────────────────────────────────┐
│ Main playlist (yours)   │◄────►│ Local copy (SQLite): songs, genres │
│ Permanent playlists     │◄─────│ Like levels (only on this device)  │
│ Playback playlist       │◄─────│ Filters, sorting, weighted shuffle │
│  (private, written by   │      └──────────────────┬─────────────────┘
│   PlayTier)             │                         │ play / pause / skip
└────────────┬────────────┘                         ▼
             └──────────────────────► Official Spotify app plays the audio
```

- PlayTier **does not play audio itself**: it controls the Spotify app (Web API on desktop, App Remote SDK on Android).
- A shuffle round or a filtered list is written to a private **playback playlist** in your account and played in order, so Spotify keeps playing it even if PlayTier is closed.
- The main playlist is downloaded again only when it changes in Spotify (`snapshot_id`).
- **Like levels live on each device** (not in Spotify). To copy them, use Settings → Like levels → Export / Import.
- Genres come from Spotify and, when missing, from MusicBrainz.

## Requirements

| What | Why |
|---|---|
| **Spotify Premium** for every user | Spotify only allows playback control for Premium accounts. |
| The **official Spotify app** on the device that plays (or Spotify on another device to control it remotely) | PlayTier sends the commands; Spotify plays the music. |
| A **Spotify Developer app** (free) | Gives you the Client ID used to log in. See below. |
| A **ListenBrainz account** (free) | Its user token is needed for Discover. Everything else works without it. |
| **Flutter 3.50.1** (stable) | To build the app. |

## Setup guide

PlayTier talks to Spotify through **your own** Spotify Developer app: you create it once (free, about 5 minutes) and paste its **Client ID** into PlayTier. Spotify keeps new apps in **Development Mode**, which allows **up to 5 users** (each one added by hand), and every app and user of one developer account share the **same API quota**, so each person uses their own app.

### Quick start

1. Download PlayTier from [Releases](https://github.com/Juan-Alexis-Dev/PlayTier/releases): the APK (Android), the tar.gz or AppImage (Linux) or the zip (Windows). Or [build it](#build-from-source).
2. Open it. Before logging in, PlayTier shows **one screen per API**, with what it is for, where to get it and the steps (values to copy included):

   | API | Needed for | What you do |
   |---|---|---|
   | **Spotify Client ID** | Everything (**required**) | Extra setup: create a Spotify developer app ([step 1](#1-create-the-spotify-developer-app)), then paste its Client ID. |
   | **ListenBrainz token** | Discover only (optional) | Only log in to ListenBrainz and copy your token ([step 2](#2-get-a-listenbrainz-token)). You can skip it: Discover asks for it when you use it. |

3. Log in with Spotify, choose your main playlist and a palette ([First launch](#first-launch)).

The keys are kept in the system's secure storage on each device. Change them any time in **Settings → API keys** (a new Client ID logs you out, so you log in with the new app).

### 1. Create the Spotify Developer app

1. Go to the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard), log in and click **Create app**.
2. Fill in a name and description (e.g. "PlayTier"). Under **Which API/SDKs are you planning to use?** check **Web API** and **Android**.
3. Add these **Redirect URIs** exactly as written:

   | Redirect URI | Used for |
   |---|---|
   | `http://127.0.0.1:43821/callback` | Login on Linux and Windows |
   | `playtier://callback` | Login on Android |
   | `playtier://app-remote` | Spotify App Remote on Android |

4. **Android only:** in **Android packages** add the package `com.juanalexisdev.playtier` and the **SHA-1** of the certificate that signs the APK you install:

   | APK | SHA-1 |
   |---|---|
   | From [Releases](https://github.com/Juan-Alexis-Dev/PlayTier/releases) | `6A:2B:3B:2E:D1:5F:A2:13:B1:F6:A0:65:79:98:25:D6:AA:44:44:16` (also shown on the Spotify screen in the app) |
   | Built by you (debug) | `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android \| grep SHA1` |
   | Built and signed by you | `apksigner verify --print-certs your.apk` (SHA-1 digest) |

5. Save, open **User Management** and add the name and e-mail of every Spotify account that will use your app (yours included, up to 5).
6. Copy the **Client ID** from **Basic Information** and paste it in PlayTier. No Client Secret is needed: PlayTier uses PKCE.

### 2. Get a ListenBrainz token

1. Log in at [listenbrainz.org](https://listenbrainz.org) (free; it uses a MusicBrainz account).
2. Open **Settings** and copy your **User token**, then paste it in PlayTier. PlayTier checks it with ListenBrainz before saving it.

Without a token, Discover shows what is missing and how to add it; search, genres, song info, lyrics and every other feature work.

### Build from source

```bash
git clone https://github.com/Juan-Alexis-Dev/PlayTier.git
cd PlayTier
flutter pub get
flutter run
```

**Optional `config.json`:** to avoid pasting your keys after every fresh install while developing, copy `config.example.json` to `config.json` (git-ignored) and run with `--dart-define-from-file=config.json`. Its keys only **prefill** the API screens; keys saved in the app win. Never publish a build made with it: the keys would be inside.

### Platform setup

<details>
<summary><b>Linux</b></summary>

```bash
# Flutter desktop build tools (Debian/Ubuntu names)
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev
# Session storage (flutter_secure_storage) and file dialogs (palettes, levels file)
sudo apt install libsecret-1-dev zenity      # or kdialog on KDE
```

A keyring service must be running (GNOME Keyring or KWallet) to keep you logged in.
</details>

<details>
<summary><b>Android</b></summary>

- Android SDK and a device with the **Spotify app installed and logged in**.
- The SHA-1 of the certificate that signs your APK in the Spotify Dashboard (step 1.4).
- Some phones (e.g. Honor/Huawei) stop Spotify in the background: set Spotify and PlayTier battery launch to **manage manually**.
</details>

<details>
<summary><b>Windows</b></summary>

- Visual Studio 2022 with the **Desktop development with C++** workload.
</details>

### Release packages

```bash
tool/build_release.sh            # on Linux: Android APK + Linux tar.gz (+ AppImage)
```
```powershell
powershell -ExecutionPolicy Bypass -File tool\build_windows.ps1   # on Windows: zip
```

The packages are built **without** `config.json`, so they carry no personal keys: every user enters their own on first launch (`--with-config` / `-WithConfig` makes a personal build with your `config.json` keys as defaults; never publish it). They go to `dist/` (git-ignored) with a `SHA256SUMS` file:

| Package | Contents |
|---|---|
| `PlayTier-<version>-android.apk` | Universal APK (arm64, arm, x86_64). |
| `PlayTier-<version>-linux-x64.tar.gz` | App bundle, `.desktop` file, icon and `install.sh` (installs it in your launcher; `--remove` uninstalls). |
| `PlayTier-<version>-x86_64.AppImage` | Single file: `chmod +x` and run. Built only if [`appimagetool`](https://github.com/AppImage/appimagetool/releases) is on `PATH` (or `APPIMAGETOOL=/path`). |
| `PlayTier-<version>-windows-x64.zip` | Unzip and run `playtier.exe` (Visual C++ runtime included). |

**Signing the APK:** create a keystore once, outside the repository, and back it up (without it you cannot publish updates that install over the old APK):

```bash
keytool -genkey -v -keystore ~/keys/playtier-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias playtier
cp android/key.properties.example android/key.properties   # then fill it in (git-ignored)
keytool -list -v -keystore ~/keys/playtier-release.jks -alias playtier | grep SHA1
```

Add that SHA-1 to the Spotify Dashboard as a second Android entry (same package), next to the debug one, put it in `AppInfo.androidReleaseSha1` (shown on the Spotify screen of the app) and in the table of step 1. Without `android/key.properties`, release APKs are signed with the debug key (testing only).

Linux packages use the system GTK, `libsecret` and a keyring (see Platform setup); build them on the oldest distribution you want to support, because they need its glibc version or newer.

From the repository, `linux/packaging/install.sh` also installs your own release build (`flutter build linux --release …` first).

### First launch

1. **API keys:** one screen for the Spotify Client ID (required) and one for the ListenBrainz token (optional, **Skip** is fine).
2. **Log in with Spotify** (your browser opens; come back to the app when it says so). A wrong Client ID? **Change API keys** under the login button.
3. **Choose your main playlist.** A playlist you own (Spotify only lets apps in Development Mode read the items of your own playlists) or your **Liked Songs**.
4. Choose what Home shows: only PlayTier playlists, or your other Spotify playlists too.
5. Pick a palette. Done: PlayTier downloads the main playlist and builds genre and artist playlists.

## Using PlayTier

| Tab | What you do there |
|---|---|
| **Home** | What is playing, quick shuffle buttons, main playlist, Liked (levels 2–5), a summary of your music and your playlists. |
| **Search & Discover** | Search Spotify and add songs; run the Discover modes or your own artists and genres. |
| **Genres** / **Artists** | Every genre and artist of the main playlist as a playlist, with search. |
| **Settings** | Account, main playlist, sync, language, API keys, like levels (export/import), playback cover, palettes, light/dark mode and background, lyrics, notification (Android), about and update check. |

In any playlist: **Play** follows the order on screen, **Shuffle** plays in the chosen mode (the arrow next to it changes the mode), tapping a song plays from there, and **⋮** on a song sets its level, adds it to the queue or removes it. The filter button builds a new temporary or permanent (optionally smart) playlist, and **⋯ More options** changes the playlist's cover.

## File formats

Both files are JSON (UTF-8, at most 1 MB) and are checked before anything is applied; a refused file lists every problem.

### Palette file

```json
{
  "name": "Emerald Night",
  "version": 1,
  "seed": "#12C66B",
  "overrides": {
    "background": "#0E1210",
    "surface": "#17201B",
    "lyricsHighlight": "#7CFFB2"
  }
}
```

| Key | Required | Rules |
|---|---|---|
| `name` | yes | Not empty, not the name of a built-in palette. |
| `version` | no | `1`. |
| `seed` | yes | `#RRGGBB`. The whole color scheme, dark and light, is generated from it (Material 3). |
| `overrides` | no | Dark mode only. Only `background`, `surface` and `lyricsHighlight`, each `#RRGGBB`. `background` and `surface` must keep text readable (WCAG contrast ≥ 4.5 with secondary text); `lyricsHighlight` needs ≥ 3 on the background. |

### Levels file

```json
{
  "app": "PlayTier",
  "version": 2,
  "exportedAt": "2026-12-13T11:30:00.000Z",
  "levels": { "4uLU6hMCjMI75M1A2tKUQC": 5, "7GhIk7Il098yCjg4BQjzvb": 3 },
  "permanentPlaylists": [
    { "id": "37i9dQZF1DXcBWIGoYBM5M", "name": "Rock + Pop" },
    {
      "id": "1h0CEZCm6IbFTbxThn6Xcs",
      "name": "Muse",
      "smart": { "autoUpdate": true, "rule": { "source": "artist:12Chz98pHFMPJEknJQMWvI" } }
    }
  ]
}
```

| Key | Required | Rules |
|---|---|---|
| `app` | yes | `"PlayTier"`. |
| `version` | yes | `2` (files with `1`, from PlayTier 1.0, still import). |
| `levels` | yes | Spotify track id → whole number 1–5. Export writes levels 2–5 only (1 is the default). |
| `exportedAt` | no | ISO 8601 date. |
| `permanentPlaylists` | no | Playlists created with PlayTier (`id`, `name`). Added on import if they still exist in your account. A smart playlist also has `smart`: `autoUpdate` and its `rule` (the page it was made from and its filters). |

Import **replaces** the levels of this device: songs in the file get their level, every other song goes back to 1, and songs that are not in the main playlist are skipped. A summary is shown before applying.

## Architecture

MVVM with repositories and services, plus a pure-Dart domain layer (Flutter's recommended app architecture), with `provider` for state.

```
lib/
├── app/        wiring: config, theme, router, adaptive shell, dependencies
├── domain/     pure Dart: models + engines (filters, sorting, weighted shuffle, LRC, validators)
├── data/       services (Spotify, MusicBrainz, ListenBrainz, Wikipedia, LRCLIB, SQLite) + repositories
├── features/   one folder per screen: View + ViewModel
└── shared/     reusable widgets and helpers
```

- Views only draw; ViewModels hold screen state; repositories return `Result<T>` and expose drift streams, so every screen updates when the data changes.
- Playback hides the platform behind a `PlaybackService` interface: App Remote on Android, Web API with adaptive polling on desktop.
- Music data sits behind a `MusicDataSource` interface (MusicBrainz + ListenBrainz + Wikipedia).
- Spotify calls follow an API budget (request counter, caches, cooldowns, adaptive polling) to stay far below the Development Mode quota.

Main packages: `provider`, `go_router`, `drift`, `http`, `app_links`, `url_launcher`, `flutter_secure_storage`, `spotify_sdk`, `file_picker`, `image`, `cached_network_image`, `flutter_cache_manager`, `home_widget`, `flutter_localizations`.

More detail: [requirements](docs/requirements.md) · [architecture](docs/architecture.md) · [roadmap](docs/roadmap.md) · [test reports](docs/testing/) · [changelog](CHANGELOG.md).

## Development

```bash
flutter analyze                                   # lints (CI)
flutter test                                      # unit, repository and widget tests (CI)
dart run tool/benchmark.dart                      # engine timings with 2,000 songs
dart run build_runner build                       # after changing drift tables
dart run flutter_launcher_icons                   # after changing assets/icon/
```

- One branch per issue, merged into `main` through a pull request with CI green.
- Commit messages: `TYPE: change` with `FEAT`, `FIX`, `DOCS`, `STYLE`, `REFACTOR`, `PERF`, `TEST`.
- Code, comments and docs in English.
- Debug builds print a summary of Spotify requests per endpoint every minute.

## Limits and known issues

- **Development Mode:** up to 5 users per Spotify app, and a quota shared by every app and user of the developer account. A `429` with a long wait means it was exceeded; PlayTier shows a message instead of waiting.
- Only playlists **you own** (or your Liked Songs) can be the main playlist, and only your own playlists can be opened with their songs or get a new cover.
- The first Discover run takes ~10–15 s (MusicBrainz allows 1 request per second); later runs use a cache.
- After updating from v0.7 or older, log out and in once (new permission for the playback cover). From 1.0, only choosing **Liked Songs** as the main playlist needs one logout/login.
- **Update on top** of the installed version (do not uninstall): like levels, the Liked page cover and the background live only on the device. They are not synced between devices: use the levels file.
- The widget and the level notification are Android only; the notification is removed when Android closes PlayTier.
- Smart shuffle searches at most once every 60 s (MusicBrainz and the Spotify quota).

## Attributions

- **[Spotify](https://www.spotify.com)**: songs, artwork and playback through the Spotify Web API and App Remote SDK. Content and artwork belong to Spotify and their owners.
- **[MusicBrainz](https://musicbrainz.org)**: artists, genres and links (CC0 data).
- **[ListenBrainz](https://listenbrainz.org)**: top songs, tag radio, similar artists and charts for Discover.
- **[Wikipedia](https://www.wikipedia.org)**: artist summaries (text under CC BY-SA 4.0).
- **[LRCLIB](https://lrclib.net)**: synced lyrics.

## Disclaimer

PlayTier is an independent personal project. It is **not affiliated with, endorsed by or sponsored by Spotify**, MusicBrainz, ListenBrainz, Wikipedia or LRCLIB. Spotify is a trademark of Spotify AB.

## License

[MIT](LICENSE) © 2026 Juan Alexis