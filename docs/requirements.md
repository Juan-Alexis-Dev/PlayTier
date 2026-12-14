# PlayTier — Requirements

> Called "Music Program" (working name) before v1.0; the final name is PlayTier (Q-3).
> Last updated: 2026-12-13 (v2.0.0: FR-16 to FR-24, FR-15.7)

## 1. Overview

Music Program is a cross-platform companion app for Spotify, built with Flutter (Android, Linux, Windows). It targets people who keep **all their music in a single Spotify playlist** and want to filter, group and shuffle it quickly without manually maintaining many playlists.

The app does **not** play audio itself. It reads the user's library through the Spotify Web API, computes filters, virtual playlists and a weighted shuffle locally, and tells the official Spotify app what to play.

## 2. Constraints

| # | Constraint | Source / reason |
|---|---|---|
| C-1 | The app owner and every user need **Spotify Premium**. | Spotify Development Mode + playback control |
| C-2 | Development Mode allows **max 5 authorized users per app**. Each person who clones the repo registers their own Client ID. | Spotify Web API (Feb 2026 changes) |
| C-3 | The official **Spotify app must be installed and running** on the device that plays audio (desktop app on Linux/Windows, Spotify app on Android). | App Remote SDK / Spotify Connect |
| C-4 | **No audio download or storage.** Ever. | Spotify Developer Terms |
| C-5 | Spotify metadata and cover art may only be **cached temporarily** for performance; the cache is re-synced, never used as a backup. | Spotify Developer Policy |
| C-6 | Spotify content must be **attributed** (Spotify logo/icon) and **link back** to Spotify. Titles are shown unmodified. | Spotify Design & Branding Guidelines |
| C-7 | No mixing with **streams from other services** (e.g. YouTube). External services may provide metadata only. | Spotify Developer Policy |
| C-8 | Removed Spotify endpoints (recommendations, related artists, audio features, artist top tracks, batch fetches, `popularity` field) must not be relied on. Spotify provides **no lyrics** through its API. | Spotify Web API changes (Nov 2024, Feb 2026) |
| C-9 | Spotify limits are **not published** and come in two kinds: a rate limit over a rolling 30-second window, and a longer **Development Mode quota** (`429` with `reason: QUOTA_EXCEEDED`, where `Retry-After` can be hours). The quota is **shared by every app and every authorized user of the developer account**. The app must stay well below it: follow the API budget (NFR-3), cache aggressively and avoid high-frequency polling. | Spotify Web API (Jul 2026 quota update) |
| C-10 | App name, logo and default theme must not imply an official Spotify product (e.g. do not copy Spotify's exact green + black look). | Spotify Branding Guidelines |
| C-11 | Lyrics are copyrighted. Free synced lyrics come from a community source (LRCLIB), not a licensed provider → lyrics feature is for personal, non-commercial use, with attribution, and can be disabled. | Lyrics licensing |
| C-12 | Music data (genres, Discover, biographies) must come from **free** sources. Last.fm requires a **Pro** account for API keys since 2026-12-01; the app uses MusicBrainz (no key, max 1 request/s), ListenBrainz (free user token) and Wikipedia instead. | Last.fm API terms (Dec 2026), ListenBrainz API |

## 3. Glossary

- **Main playlist** — A regular Spotify playlist owned by the user that holds all their music, or the user's Spotify **Liked Songs** (FR-16). Single source of truth.
- **Liked Songs** — Spotify's own saved-tracks collection ("Tus me gusta"). Not the same as the app's **Liked page** (FR-7), which lists tracks with level 2–5.
- **"Adding" a song** — Adding it to the main playlist (replaces the idea of "downloading").
- **Like level** — Integer 1–5 stored by the app per track, on each device. Default 1.
- **Virtual playlist** — A list computed inside the app (by genre, artist, filters). Not created in Spotify.
- **Subplaylist** — Any playlist derived from the main playlist: virtual (genre/artist) or created by the user from filters.
- **Temporary playlist** — Played through the playback playlist; nothing permanent is saved.
- **Permanent playlist** — A real playlist created in the user's Spotify account.
- **Smart playlist** — A permanent playlist that stores the filters it was created with and gets new matching tracks of the main playlist automatically (FR-17).
- **Round** — The play order the app wrote to the playback playlist for one shuffle (or Play) start. The in-app queue is built from it (FR-18).
- **Playback playlist** — A private Spotify playlist owned by the app where the computed play order is written so Spotify plays it in order.
- **Theme palette** — A named color set (seed color + optional overrides) that styles the whole app, in dark or light mode (FR-15).
- **Levels file** — A JSON file with the like levels and the app's permanent playlists, used to copy them from one device to another (FR-3.5).
- **API budget** — The maximum number of Spotify Web API calls each action may use (NFR-3).

## 4. Functional requirements

### FR-1 Authentication & onboarding
- FR-1.1 Log in with Spotify using OAuth 2.0 Authorization Code + PKCE (no client secret in the app).
- FR-1.2 On first run, the user selects which of their playlists is the main playlist, or their Spotify Liked Songs (FR-16).
- FR-1.3 On first run, the user chooses what Home shows under "Your playlists": **only playlists created with the app**, or **also their other Spotify playlists**.
- FR-1.4 On first run, the user picks a theme palette (FR-15).
- FR-1.5 All onboarding choices can be changed later in Settings.
- FR-1.6 The app creates (or reuses) its private playback playlist.

### FR-2 Library sync
- FR-2.1 Sync the main playlist into a local cache: track, artists, album, duration, release date, `added_at`, cover URL.
- FR-2.2 Detect changes using the playlist `snapshot_id`; only re-sync when it changes. Liked Songs has no `snapshot_id` (FR-16.3).
- FR-2.3 A new track in the main playlist (added from this app or from Spotify) gets like level 1 and is automatically placed in the matching virtual playlists.
- FR-2.4 A track removed from the main playlist disappears from all virtual playlists and its like level is deleted. Permanent playlists already created in Spotify are not modified. A track can be removed from the main playlist (with confirmation) or from a permanent playlist with the track options sheet (FR-11.8); the local copy is updated with the `snapshot_id` returned by Spotify, without a full download.
- FR-2.5 Genre enrichment: use Spotify artist genres first; if empty, MusicBrainz artist genres. (Until v0.8 Last.fm tags were a middle step, C-12.)
- FR-2.6 When the app adds a track to the main playlist (Search, "Add music", Now Playing), it inserts the track into the local cache with the data it already has and stores the `snapshot_id` returned by Spotify. It does **not** download the whole playlist again.
- FR-2.7 A track added from the app and not shown locally yet is never added twice: repeated taps and parallel calls do nothing, and the button shows "Added".

### FR-3 Like levels
- FR-3.1 Every track in the main playlist has a level from 1 to 5 (default 1). Shown as 5 stars/hearts; UI to raise/lower it.
- FR-3.2 Levels are stored **locally on each device**. They are **not synced automatically** between devices; they can be copied manually with a levels file (FR-3.5).
- FR-3.3 The level can be set **without playing the track**: long press on a track in any track list (or its "More options" button on desktop) opens a sheet with cover, title and the 5 stars. Tracks not in the main playlist show the stars disabled (same rule as FR-12.4).
- FR-3.4 Track lists show a small "★N" badge next to the duration for tracks with level 2–5.
- FR-3.5 **Levels export/import** (Settings):
  - **Export** saves a levels file (JSON) with every track at level 2–5 and the permanent playlists created with the app (id and name; from v1.3 also the criteria of smart playlists, FR-17.6).
  - **Import** reads a levels file, validates it (app name, format version, levels 1–5) and shows a summary before applying: tracks with a level, tracks not in the main playlist (skipped), permanent playlists.
  - Import **replaces** the levels: tracks in the file get their level, every other main track goes back to level 1, so both devices end up the same. Permanent playlists from the file are added to the app's list if they still exist in the user's Spotify account.
  - Moving the file between devices is up to the user (cloud drive, cable, messaging app).

Levels file format (draft):

```json
{
  "app": "PlayTier",
  "version": 1,
  "exportedAt": "2026-11-26T11:30:00Z",
  "levels": { "4uLU6hMCjMI75M1A2tKUQC": 5, "7GhIk7Il098yCjg4BQjzvb": 3 },
  "permanentPlaylists": [{ "id": "37i9dQZF1DXcBWIGoYBM5M", "name": "Rock + Pop" }]
}
```

From v1.3 the file is `"version": 2`: a smart playlist (FR-17.6) adds `"smart": { "autoUpdate": true, "rule": { "source": "artist:<id>", "levels": [4, 5] } }` to its entry. The rule is the page it was created from (`main`, `liked`, `genre:<genre>`, `artist:<id>`) plus its filters (`genres`, `artists`, `albums`, `levels`, `yearFrom`, `yearTo`, `addedFrom`, `addedTo`; empty ones left out). Version 1 files are still imported.

### FR-4 Weighted shuffle
- FR-4.1 Applies to any list: main playlist, virtual playlist, filter result, Liked page.
- FR-4.2 Each track appears **as many times as its level** in one shuffle round (level 3 → 3 times).
- FR-4.3 Copies of the same track must have **at least 1 different track between them**; the algorithm maximizes the distance between copies.
- FR-4.4 If the constraint cannot be met (e.g. very short list), extra copies that would violate it are dropped.
- FR-4.5 When a round ends, a new round with a new order is generated and playback continues.
- FR-4.6 The order is written to the playback playlist (in chunks of ≤100 items) and played in order with Spotify's own shuffle off. If the app is closed, Spotify keeps playing that playlist (and repeats it with repeat mode on); when the app is open it regenerates the next round.
- FR-4.7 Example: A, B, C, D (level 1), E (level 2), F (level 3) → 9 plays, e.g. `F B E D F A C E F`.
- FR-4.8 **Shuffle modes** (v1.1), chosen from the Shuffle button:
  - **Normal:** every track once per round, whatever its level.
  - **By levels:** FR-4.2 to FR-4.6 (the v1.0 behavior).
  - **Smart:** every track once, plus suggested tracks (FR-19).
  - **Smart by levels:** by levels, plus suggested tracks (FR-19).
  The last mode used is remembered. All modes use the same API budget as a weighted round (NFR-3).

### FR-5 Filters & sorting
- FR-5.1 Filter types: genre, artist, album, like level, release year, date added.
- FR-5.2 Multiple filters can be active at once. Values of one type are combined with **OR** (Rock OR Pop). **Genres, artists and albums add up** (OR also between these types: bolero OR artist X gives every bolero track plus every track of X). **Like level, release year and date added narrow** that result (AND): (Rock OR artist X) AND level 3. *(Until v1.1 every type was combined with AND.)*
- FR-5.3 Filter value lists are ordered by frequency in the current list (most common genre/artist first).
- FR-5.4 Sort options, applied to the filtered result: date added (newest/oldest), title, artist, album, duration, like level.
- FR-5.5 A filtered result can be played (temporary) or saved (permanent) via FR-8.
- FR-5.6 **Saved sort** (v1.1): the sort order of each playlist view (main, Liked, each genre, artist and permanent playlist) is saved per playlist and restored on the next launch, before the list is shown. The active-filters bar shows it with a button to go back to the playlist order. Filters are not saved: they are chosen with "New subplaylist" to create a playlist.
- FR-5.7 **Filter search** (v1.1): the filter panel has a search field that matches every filter type at once, ignoring case and accents ("sia" → artist "Sía"; "pop" → genres pop, k-pop, synth-pop…). Results are grouped by type with their track count. Local only (0 API calls).

### FR-6 Virtual playlists
- FR-6.1 **Genres page:** one virtual playlist per genre present in the main playlist. A track with several genres appears in several playlists.
- FR-6.2 **Artists page:** one virtual playlist per artist present in the main playlist (featured artists included).
- FR-6.3 Virtual playlists update automatically after each sync. Nothing is created in Spotify. Because they are computed from the main playlist, every device shows the same virtual playlists.

### FR-7 Liked page
- FR-7.1 Shows tracks with level 2–5, each **once**.
- FR-7.2 Has a level filter (only on this page): checkboxes 2, 3, 4, 5; all active by default. It only shows/hides tracks.
- FR-7.3 Shuffle from this page uses FR-4 weights.

### FR-8 Playlist creation with preview
- FR-8.1 Before creating any playlist (from filters or Discover), show a preview with:
  - provisional name (generated from the active filters, editable),
  - image (cover mosaic of the first tracks),
  - track list where any track can be removed.
- FR-8.2 Choose **Temporary** (plays via the playback playlist, nothing saved) or **Permanent** (creates a real playlist in Spotify).
- FR-8.3 A Permanent playlist created from filters has the option "Add new songs automatically" (on by default), which makes it a smart playlist (FR-17). Not offered for Discover playlists.

### FR-9 Search & adding music
- FR-9.1 Spotify search by track, artist or album.
- FR-9.2 Results show whether the track is already in the main playlist.
- FR-9.3 "Add" from Search = add to the main playlist; it then flows through FR-2.3.
- FR-9.4 "Add music" inside a **permanent playlist** adds the track to that playlist **and** to the main playlist (if missing).
- FR-9.5 "Add music" is **hidden** in genre and artist virtual playlists.
- FR-9.6 Search starts with **2 or more characters**, after a **600 ms** pause in typing (or on submit). The last 20 queries are cached for 10 minutes; a repeated query makes no request.

### FR-10 Discover
- FR-10.1 **New music from your artists:** tracks from the user's artists that are not in the main playlist, ranked by ListenBrainz popularity (`popularity/top-recordings-for-artist`).
- FR-10.2 **New music from your genres:** first, tracks of the user's top genres from artists already in the main playlist that the user doesn't have; then popular tracks of those genres (ListenBrainz `lb-radio/tags`) from any artist.
- FR-10.3 **Music you could like** (inside your taste): tracks from artists similar to the ones the user listens to (ListenBrainz `lb-radio/artist`); "similar tracks" are popular tracks of the most similar artists. Similar genres have no free source and are not used (C-12).
- FR-10.4 **Music to try** (outside your taste): popular genres, artists and tracks that are **different** from the user's library — common genres (built-in list + MusicBrainz genres) and ListenBrainz sitewide charts, excluding the user's genres and artists.
- FR-10.5 **Own parameters:** input with autocomplete where the user picks artists and/or genres as chips, then runs FR-10.1 / FR-10.2 with them. Suggestions: the library first, then any artist (MusicBrainz search, 600 ms debounce, last 20 queries cached 10 min) and any genre (MusicBrainz genre list, read once), and the typed text as a genre unless it is the name of a suggested artist.
- FR-10.6 Results from the music data sources are matched to Spotify tracks via Spotify search. Tracks already in the main playlist are excluded.
- FR-10.7 Results always go through the preview (FR-8). **Permanent → only a new playlist is created in Spotify; the tracks are NOT added to the main playlist.** The user can add individual tracks to the main playlist afterwards (e.g. from Now Playing, FR-12.4).
- FR-10.8 Each run picks its seeds at random from a pool of the best artists/genres/favourites, so running a mode again gives a different list.
- FR-10.9 **Search budget:** a run makes at most **40 new Spotify searches**, at most **3 at a time**. Music data → Spotify matches (found or not) are cached **on disk for 30 days** and cost nothing on later runs. A Discover playlist has **up to 40 tracks** (≈ 1 search per track), so every cached match saves a search.
- FR-10.10 **Cooldown:** the same mode (or "Own parameters") can run again only after **60 seconds**; the card shows the time left.
- FR-10.11 If Spotify, ListenBrainz or MusicBrainz starts limiting requests during a run, the tracks found so far are kept. If none were found, the message says which service is limiting and asks to try again in a few minutes. A run never waits on a long `Retry-After`.

### FR-11 Playback control
- FR-11.1 Play/pause, next, previous, seek, repeat, current track display.
- FR-11.2 Select target device (e.g. control the PC from the phone).
- FR-11.3 Android: Spotify App Remote SDK (push updates of player state). Linux/Windows: Web API player endpoints (Spotify Connect).
- FR-11.4 On desktop, playback position is obtained by polling the player and interpolated locally with a timer. Polling is adaptive: with the window focused, every **10 s** while playing and every **30 s** while paused or with no active device; with the window **not focused**, every **60 s** (on Linux/Wayland a minimized window is only reported as "not focused"); **stopped** while the window is hidden or the app is in the background (where the system reports it). An extra poll is made right after a command (play, skip, seek), when the local timer reaches the end of the track (focused window only) and when the window gets the focus back.
- FR-11.5 Clear message when no active Spotify device is found.
- FR-11.6 **Play and Shuffle** always start the list on screen: Play follows the order on screen (current sort), Shuffle writes a new round. One start runs at a time and a new tap replaces one still starting. Right after the playback playlist is rewritten, the app checks that Spotify plays the expected first track and starts the playlist again if it does not (at most 2 times).
- FR-11.7 **Tap a track** in any playlist view → it starts playing and the tracks after it (order on screen) come next; earlier tracks are left out.
- FR-11.8 **Track options sheet** (long press / "More options"): like level (FR-3.3), **Add to queue** (Spotify queue; a weighted shuffle keeps going after queued tracks) and **Remove from playlist** (main playlist with confirmation, permanent and own Spotify playlists; not in Liked, Genres or Artists).
- FR-11.9 **Android resync:** when the app opens (logged in) and when it comes back from the background, the App Remote connection is checked or made again (never with the consent screen) and the player state is read once. If Spotify is closed, Now Playing and the mini-player stop showing the old track.
- FR-11.10 **Playback playlist cover:** the playback playlist gets a cover — a default image bundled with the app, or a JPEG/PNG imported in Settings (cropped to a square, ≤ 256 KB JPEG). It is uploaded only when it changes (`ugc-image-upload` scope).
- FR-11.11 **Now playing highlight** (v1.1): when the current track is in the playlist on screen, its row is highlighted with a theme color and an animated equalizer icon (still while paused; no animation when the system asks to reduce motion). A button scrolls to it. Uses the player state already known (0 API calls).

### FR-12 Now Playing (song view)
- FR-12.1 Top: context playlist name, track name and artist.
- FR-12.2 Center: cover art (links to the track in Spotify, with Spotify attribution).
- FR-12.3 Bottom: standard controls (FR-11) plus **5 stars/hearts** to set the like level. Tapping star N sets level N; minimum is 1.
- FR-12.4 If the playing track is not in the main playlist (e.g. a Discover playlist), the stars are disabled and an "Add to main playlist" button is shown.
- FR-12.5 Buttons: **Lyrics** (FR-13) and **About** (FR-14).

### FR-13 Lyrics view — conditional
- FR-13.0 **Go/no-go:** this feature is built only if the lyrics spike (milestone v0.0b) passes: LRCLIB must have synced lyrics for **≥ 70%** of the author's main playlist and line highlighting must stay in sync on both Android and desktop. Otherwise the feature is dropped and the Lyrics button is removed.
- FR-13.1 Replaces the song view. Top: playlist name, track name, artist and a back button to the song view.
- FR-13.2 Rest of the screen: lyrics only.
- FR-13.3 Synced lyrics: the current line is highlighted with the theme's highlight color and auto-scrolled into view, following the playback position (FR-11.4). Word-level highlight only if the source provides it. The Lyrics view uses the interpolated position and adds **no extra polling** (at most one poll when it opens).
- FR-13.4 Fallback: plain lyrics without highlight; if none, a "No lyrics available" message.
- FR-13.5 Source: LRCLIB (free, no API key), queried by track name, artist, album and duration. Lyrics cached locally. LRCLIB is credited in the view.

### FR-14 About view
- FR-14.1 Modal/sheet with the artist biography from Wikipedia (English, else Spanish; the article MusicBrainz links through Wikidata, else an article titled like the artist that is about music), MusicBrainz genres and tags, and the like level. Track descriptions have no free source (C-12): the track shows its tags and a MusicBrainz link.
- FR-14.2 If nothing is available, show basic metadata (album, release date, duration).

### FR-15 Themes and color palettes
- FR-15.1 Every palette works in **dark and light mode** (light mode since v1.2). Settings has a mode selector: **System** (default), **Light**, **Dark**; the choice persists across launches.
- FR-15.2 Preloaded palettes (seed colors):

  | Palette | Seed |
  |---|---|
  | Green (default) | `#12C66B` |
  | Purple | `#8B3DFF` |
  | Blue | `#2F7BFF` |
  | Amber | `#F5A524` |
  | Coral | `#FF5C5C` |

- FR-15.3 Each palette is defined by a **seed color** plus optional overrides; the full color scheme is generated from the seed (Material 3 `ColorScheme.fromSeed`, with `Brightness.dark` or `Brightness.light`). Overrides apply to dark mode only; light mode uses the generated scheme, so the palette file format does not change.
- FR-15.4 The user can **import** a palette from a JSON file and **export** any palette to share it.
- FR-15.5 Imported palettes are validated (valid hex colors, required fields, minimum text contrast in both modes) before being applied; invalid files show an error.
- FR-15.6 Palette selection applies immediately and persists across launches.
- FR-15.7 **App background:** an image from the device (JPEG or PNG) behind every screen, under a layer of the palette's surface color so text stays readable in both modes. Kept only on this device (resized to at most 1600 px); can be removed.

Palette file format (draft):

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

### FR-16 Liked Songs as main playlist (v1.3)
- FR-16.1 The main playlist selector (onboarding and Settings) adds **Liked Songs** as one more option. Any of the user's own playlists can still be chosen, as before.
- FR-16.2 Liked Songs is read with `GET /me/tracks` (scope `user-library-read`; older sessions need one logout/login). Same budget as a playlist: 1 + 1 per 50 tracks.
- FR-16.3 It has no `snapshot_id`. Changes are detected with the first page (`limit=1`: total and newest `added_at`), 1 call; a manual sync in Settings re-reads everything.
- FR-16.4 Adding and removing use `PUT /me/library` and `DELETE /me/library` (Spotify URIs, Feb 2026 API). FR-2.6 and FR-2.7 still apply.
- FR-16.5 Liked Songs cannot be started as a playback context in order, so **Play** goes through the playback playlist, like a shuffle (FR-4.6).
- FR-16.6 Switching the main playlist between a playlist and Liked Songs keeps the levels of the tracks that are in both.

### FR-17 Smart playlists (v1.3)
- FR-17.1 A smart playlist (FR-8.3) stores the page it was created from (main, Liked, a genre or an artist) and the `FilterCriteria` applied to it; on Liked, hidden levels count as a level filter. Permanent playlists created before v1.3, and those made from another Spotify playlist, have no criteria and stay as they are.
- FR-17.2 After each sync **and** after genre enrichment (genres arrive later than the sync, FR-2.5), the tracks added to the main playlist since the playlist's last check that match its criteria are added to it. Batched: 1 call per 100 tracks per playlist.
- FR-17.3 Only tracks added to the main playlist after the last check are considered, so a track the user removes by hand from a smart playlist is not added back.
- FR-17.4 Removing a track from the main playlist does **not** remove it from smart playlists (same rule as FR-2.4).
- FR-17.4a A song is judged once, when it arrives: its like level is still 1 then, so rules on Liked or on levels 2–5 only take songs whose level was raised before the check. A rule on genres waits up to 3 days for the genres of a new artist (FR-2.5) before judging the song.
- FR-17.5 A short notice says what was added (e.g. "2 songs added to good kid"). The option can be turned off per playlist.
- FR-17.6 The levels file (FR-3.5) includes each smart playlist's criteria. Its format moves to `"version": 2`; version 1 files are still imported (their playlists come in without criteria).

### FR-18 Queue view (v1.1)
- FR-18.1 A **Queue** sheet, opened from Now Playing and the mini-player, shows: the current track, the tracks queued from PlayTier (FR-11.8) and the rest of the current round.
- FR-18.2 The round and the tracks queued from PlayTier are saved locally, so they survive closing the app. Logging out forgets them. Spotify always plays queued tracks before the next track of the list, so when the round has moved on (not "previous") the queued tracks still listed already played and are dropped.
- FR-18.3 The queue **follows playback**: when the track changes it moves forward on its own, from the player state already known (0 API calls).
- FR-18.4 When the app opens or comes back from the background, the current track is found in the saved round and the position is recalculated, even if several tracks played while the app was closed. If the current track is not in the round (something else was started from Spotify), the queue says so instead of guessing.
- FR-18.5 Tapping a track of the round jumps to it. Not available after **Play** of a Spotify playlist in its order: the list on screen skips local, unplayable and repeated items, so its positions may not be the playlist's (tap the track in the playlist instead).
- FR-18.6 Optional setting **"Sync queue with Spotify"** (off by default): reads Spotify's real queue on each track change and when the app opens, to also show tracks queued from the Spotify app (1 call per track change). Requires the Web API queue endpoint to be available in Development Mode (checked before building it).

### FR-19 Smart shuffle (v1.3)
- FR-19.1 Two shuffle modes (FR-4.8), **Smart** (every track once) and **Smart by levels**: a round of that kind mixed with tracks **like the list on screen** (filters included), about **1 suggestion per 4 tracks**, never tracks already in the main playlist.
- FR-19.2 Each smart shuffle of a list makes **one** Discover search seeded with that list: new tracks of its most frequent artists (FR-10.1) and genres (FR-10.2), about half each (≤ 40 searches; cached matches are free). Every start searches again (no reuse between lists); artists and genres, and the artists of those genres, come only from that list, never from the rest of the library. Searches are at least **60 s** apart: within that time the same list reuses its last search, and another list gets no suggestions and says how long to wait. Never one search per round. While it searches, the Shuffle button says "Finding suggestions…".
- FR-19.3 Suggested tracks are marked in the queue and in Now Playing, with **Save to main playlist** (FR-2.6) and **Not interested** (kept in a local list; never suggested again).
- FR-19.4 Without a ListenBrainz token, the missing-key dialog is shown and the same mode plays without suggestions (Smart → Normal, Smart by levels → By levels).

### FR-20 Languages (v1.2)
- FR-20.1 The app is available in **English and Spanish**. Settings has a language selector: **System** (default), **Español**, **English**; the choice persists.
- FR-20.2 Every UI text comes from translation files (ARB, `gen-l10n`), with plurals and dates formatted per language (NFR-12). Code without a `BuildContext` (ViewModels, repositories) reads texts from `AppText.current`, which follows the language in use.
- FR-20.3 Spotify data (track, artist, playlist names) and genre names are never translated.

### FR-21 Android home screen widget (v1.4)
- FR-21.1 Android only. A widget (4×2, min. 3×2) looks like the "Now playing" card at the top of Home: the same gradient of the app's palette and mode, **the cover, "Now playing"/"Paused", the title, the artists and the like level (stars)**; "Nothing playing" when there is none, and "Not in your main playlist" for a track without a level. Tapping it opens the app on Now Playing. It has no play/pause button: playback controls stay in Spotify's own notification and widget.
- FR-21.2 It updates on events only (track change, level change from the app or the notification). If Android closes the app, the widget keeps the last state until the app runs again. 0 API calls.

### FR-22 Android notification with level (v1.4)
- FR-22.1 Android only. A notification like the widget shows the current track's **title, artists and stars** (and the cover when expanded), with actions **Lower level**, **Raise level** and **Open PlayTier** (Lower is hidden at 1 star, Raise at 5; a track outside the main playlist shows "Not in your main playlist" and only Open). It complements Spotify's own media notification; it has no playback controls. Hidden when nothing is playing.
- FR-22.2 Visible on the lock screen. Turned on in Settings (off by default, because Android 13+ asks for permission; if it is denied, the option stays off).
- FR-22.3 It uses the same "current track + level" state as the widget, and a level change from it also updates the widget. It is not a foreground service (the app plays no audio): when Android closes the app it is removed, since nothing would update it.

### FR-23 Update check (v1.4)
- FR-23.1 At most once a day (at startup) the app reads the latest GitHub Release of the repository (`/releases/latest`: no drafts or pre-releases; GitHub API without a token). If its version is newer than the installed one (`AppInfo.version`, the same as `pubspec.yaml`), Settings → About shows a notice with a link to the Release. The last answer is saved, so the notice also shows offline.
- FR-23.2 On by default; can be turned off in Settings → About. No Spotify calls.

### FR-24 Playlist covers
- FR-24.1 From **More options** in a playlist, **Change cover** uploads an image from the device (JPEG or PNG, cropped to a square) as the cover in Spotify. Offered for the main playlist, permanent subplaylists and the user's own playlists; not for genre/artist playlists or Liked Songs. The **Liked** page (levels 2–5) also gets a cover, kept only on this device (it is not a Spotify playlist), with **Use default cover** to go back. Spotify only lets the owner do it (`ugc-image-upload`).
- FR-24.2 The new cover shows in the playlist and in Home without a manual refresh (up to 3 extra calls to read the new cover URL).

## 5. Screens and navigation

Navigation: bottom bar on phones, side navigation rail on desktop (Linux/Windows), same 5 destinations. A **mini-player** bar sits above the bottom bar (phones) or at the bottom of the window (desktop) and opens the song view.

| # | Screen | Content |
|---|---|---|
| 1 | **Home** | Two large cards: Main playlist and Liked playlist. Below: "Your playlists" grid (content depends on FR-1.3). **From v1.2:** header with the current track (or "Continue" when nothing plays), quick actions for the shuffle modes (FR-4.8; smart shuffle joins in v1.3), a summary of the main playlist (tracks, hours, top 5 genres and artists; local, 0 API calls) and "Your playlists" (newest first). On a wide window the cards and the summary sit side by side. |
| 2 | **Search & Discover** | Search bar on top. Text: "Want new music? Try these:". "Own parameters" input (FR-10.5). Four cards in a 2×2 grid: New music from your artists / from your genres / you could like / to try. |
| 3 | **Genres** | Search bar to find a genre. Symmetric grid of genre cards (name, track count, cover mosaic), ordered by track count. |
| 4 | **Artists** | Same layout as Genres, with artist content. |
| 5 | **Settings** | Generic settings page: account, main playlist, Home playlists option, sync (manual sync, last sync time), like levels (export/import, FR-3.5), theme palettes (select/import/export), lyrics on/off, about the app and attributions. **From v1.1–v1.4:** queue sync with Spotify (FR-18.6), language (FR-20), light/dark mode (FR-15.1), notification on/off (FR-22.2), update check on/off (FR-23.2). |

Shared screens:

- **Playlist view** (Spotify-like layout). Header: cover, name, track count. Action row: **Play**, **Shuffle** (weighted; from v1.1 with a mode menu, FR-4.8), **Sort**, **New subplaylist** (opens filter panel → preview FR-8), **Add music** (FR-9.4/9.5), **More options**. Then the track list (level badge FR-3.4; long press / "More options" per track → level sheet FR-3.3).
- **Playlist preview** (FR-8).
- **Now Playing** (FR-12), **Lyrics** (FR-13), **About** (FR-14), **Queue** (FR-18).

Layout must be symmetric and responsive.

## 6. Non-functional requirements

- NFR-1 Platforms: Android, Linux, Windows.
- NFR-2 Filtering, sorting and shuffle run locally; results in < 200 ms for a 2,000-track library.
- NFR-3 **Spotify API budget.** Normal use must stay well below the Development Mode quota (C-9). Targets, in Spotify Web API calls:

  | Action | Budget |
  |---|---|
  | Filters, sorting, preview, like levels | 0 (local) |
  | Open the app, playlist unchanged | 1 (`snapshot_id` check) |
  | Sync when the playlist changed | 1 + 1 per 50 tracks |
  | Search | 1 per new query (0 if cached, FR-9.6) |
  | Add to main playlist | 1–2 (FR-2.6) |
  | Play / Temporary | 1 + 1 per 100 tracks |
  | Weighted shuffle round | 1 per 100 queued items + 1 |
  | Create a permanent playlist | 1 + 1 per 100 tracks |
  | Genre enrichment | 1 per new artist, once |
  | One Discover run | ≤ 40 searches (FR-10.9) |
  | Listening on desktop | ≤ 6 per minute while playing and focused; 1 per minute without the focus; 0 when hidden (FR-11.4) |
  | Lyrics view open | 0 extra (FR-13.3) |
  | Android playback (App Remote SDK) | 0 |
  | Open the app, Liked Songs as main | 1 (FR-16.3) |
  | Smart playlists after a sync | 1 per 100 new matching tracks, per playlist (FR-17.2) |
  | Queue view | 0; with "Sync queue with Spotify" on, 1 per track change (FR-18.6) |
  | Smart shuffles (both) | Same as a weighted round, plus one Discover search per list when it starts (≤ 40 searches; 60 s between searches, FR-19.2) |
  | Widget, notification, update check | 0 |

- NFR-4 Core logic (filters, sort, weighted shuffle, name generator, LRC parser, palette validation, levels file codec) is pure Dart and covered by unit tests.
- NFR-5 No secrets in the repository; Client ID and ListenBrainz token loaded from local config (`config.json`).
- NFR-6 README documents setup: Spotify Developer app, redirect URIs, Premium requirement, 5-user limit, free ListenBrainz token, data source attributions, palette and levels file formats.
- NFR-7 Responsive layout: phone (bottom navigation) and desktop (navigation rail).
- NFR-8 All colors come from the active theme; no hard-coded colors in widgets.
- NFR-9 **Request counter** (debug builds): the Spotify HTTP client counts requests per endpoint and logs a summary every 5 minutes, so NFR-3 can be checked with real numbers.
- NFR-10 **Network robustness:** every Spotify, ListenBrainz and Wikipedia request times out after 15–20 s (MusicBrainz requests are queued at 1 per second). On `429`, the client waits and retries only when `Retry-After` is ≤ 10 s; longer waits fail at once with a clear message instead of a spinner that never ends.
- NFR-11 **Cover images** (v1.1): track lists use the Spotify image closest to 300 px (the largest is only for Now Playing), decoded at the size shown, with a disk cache and retry. A second launch does not download covers again.
- NFR-12 **Translatable UI** (v1.2): no hard-coded UI text in widgets or ViewModels; every string comes from the translation files (FR-20), and both language files have the same keys (checked by a test).
- NFR-13 **Skeleton loading** (v1.2): while a screen or sheet loads its content (track lists, card grids, lyrics, track info, devices, the Home summary), it shows grey placeholders with the shape of that content instead of a spinner. They pulse softly, stay still when the system turns animations off, and screen readers hear "Loading" once. Small actions (a button that is working, "Load more") keep a spinner.

## 7. External data sources

| Source | Used for | Auth |
|---|---|---|
| Spotify Web API | Library, search, playlists, playback (desktop) | OAuth PKCE |
| Spotify App Remote SDK | Playback (Android) | Spotify app login |
| MusicBrainz API | Genre fallback, artist ids and search, genre list, Wikidata links, recording tags | None (User-Agent required, 1 request/s) |
| ListenBrainz API | Popular tracks per artist and tag, similar artists (LB Radio), recording names, sitewide charts | Free user token (`LISTENBRAINZ_TOKEN`) |
| Wikipedia / Wikidata | Artist biographies (CC BY-SA) | None (User-Agent required) |
| ~~Last.fm API~~ | Used until v0.8; API keys need a Pro account since 2026-12-01 (C-12) | — |
| LRCLIB | Synced and plain lyrics (conditional, FR-13.0) | None |

## 8. Out of scope

- Playing or downloading audio inside the app.
- Audio features (tempo, energy, danceability).
- Any non-Spotify streaming source (YouTube, local files).
- Podcasts and audiobooks.
- iOS, macOS, web.
- Commercial distribution / Extended Quota Mode.
- Licensed lyrics providers (e.g. paid Musixmatch plans).
- Visual theme editor inside the app (palettes are imported as files).
- Home screen widgets and level notifications on Linux and Windows (FR-21 and FR-22 are Android only).
- Languages other than English and Spanish.
- **Automatic** cross-device sync of like levels (no backend). Manual copy with a levels file is supported (FR-3.5).
- Per-user limits on how many playlists or searches a user makes (the API budget, NFR-3, is used instead; Discover only has a short cooldown, FR-10.10).

## 9. Milestones

| Version | Scope |
|---|---|
| v0.0a | Technical spike: login + playback control on Linux, Windows and Android |
| v0.0b | Lyrics spike: LRCLIB coverage over the main playlist + line sync test → go/no-go for FR-13 |
| v0.1 | Auth, onboarding, sync + local cache, navigation shell, theme system with presets, playlist view |
| v0.2 | Filters + sorting + preview + temporary/permanent playlists |
| v0.3 | Like levels (Now Playing and track lists) + weighted shuffle + Liked page + Now Playing view + mini-player |
| v0.4 | Genres and Artists pages (virtual playlists) + genre enrichment |
| v0.5 | Search + add music |
| v0.6 | Discover |
| v0.6.1 | API budget: request counter, adaptive desktop polling, add-to-main without full re-sync, Discover disk cache + cooldown, search cache (NFR-3, NFR-9, FR-2.6, FR-9.6, FR-10.9–10.10, FR-11.4) |
| v0.7 | About view + lyrics (if v0.0b passed) + palette import/export + levels export/import |
| v0.8 | Playback and fixes: Play/Shuffle start the right list, tap a track to play, Android resync, add to queue, remove from playlist, playback playlist cover, Discover with any artist/genre, Last.fm replaced by free sources |
| v1.0 | Polish and release (public Release `v1.0.0`) |
| v1.1 *(internal)* | Cover images, now playing highlight, queue view, shuffle modes, saved sort, filter search (NFR-11, FR-11.11, FR-18, FR-4.8, FR-5.6, FR-5.7) |
| v1.2 *(internal)* | Languages, light mode, new Home (FR-20, FR-15.1, NFR-12) |
| v1.3 *(internal)* | Smart playlists, Liked Songs as main, smart shuffle (FR-17, FR-8.3, FR-16, FR-19) |
| v1.4 *(internal)* | Android widget and notification, update check (FR-21, FR-22, FR-23) |
| v2.0 | Public Release of v1.1–v1.4, plus four shuffle modes, playlist covers and app background (FR-4.8, FR-24, FR-15.7) |

Internal versions get a git tag (`v1.x.0`) but no GitHub Release; only `v2.0.0` is published.

## 10. Open questions

- ~~**Q-3** Final app name and logo.~~ Resolved: PlayTier, author's own logo.

## 11. Decision log

| Date | Decision |
|---|---|
| 2026-11-12 | App is a Spotify controller; no audio download/playback in-app. |
| 2026-11-12 | Main playlist is a regular Spotify playlist. |
| 2026-11-12 | Genre/artist playlists are virtual (in-app only). |
| 2026-11-12 | Filters: OR within same type, AND across types. |
| 2026-11-12 | Like levels stored in the app; Liked page shows levels 2–5 once, with level filter. |
| 2026-11-12 | Weighted shuffle via private playback playlist. |
| 2026-11-12 | External data: Last.fm (primary), MusicBrainz (fallback). YouTube idea discarded. |
| 2026-11-13 | Mini-player + navigation rail on desktop; Shuffle button in playlist view. |
| 2026-11-13 | "Own parameters" uses autocomplete chips. |
| 2026-11-13 | "Music you could like" = inside taste; "Music to try" = outside taste. |
| 2026-11-13 | "Add music" in permanent playlists also adds to main; hidden in virtual playlists. |
| 2026-11-13 | Home playlists option asked during onboarding. |
| 2026-11-13 | Settings is the 5th tab (generic settings page). |
| 2026-11-13 | Lyrics are conditional on a coverage/sync spike (≥ 70% synced). |
| 2026-11-13 | Multiple preloaded dark palettes (green default, purple, blue, amber, coral) + JSON import/export. |
| 2026-11-13 | Like levels are device-local; no cross-device sync, no backend. |
| 2026-11-13 | Discover → Permanent creates a playlist only; tracks are not added to the main playlist. |
| 2026-11-26 | Levels can also be set from track lists without playing (long press / "More options" → level sheet), and lists show a "★N" badge for levels 2–5 (FR-3.3, FR-3.4). Added to v0.3 as issue 9; device selector moves to issue 10. |
| 2026-11-26 | Levels and the app's permanent playlists can be copied between devices with a JSON levels file (export/import in Settings, FR-3.5). Import replaces the levels so both devices match. Chosen over storing levels in Spotify playlists or a backend. Planned for v0.7, next to palette import/export (shared `FileService`). |
| 2026-11-28 | "Own parameters" suggestions come from the user's library (artists and genres); searching any artist is left for later (done in v0.8, FR-10.5). |
| 2026-11-28 | Wayland does not tell apps that their window is minimized, only that it lost the focus. Desktop polling therefore slows to every 60 s without the focus, and stops only where the system reports a hidden window (FR-11.4). |
| 2026-11-28 | Discover hit Spotify's `429 QUOTA_EXCEEDED` (over 100 searches per run, plus desktop polling every 5 s and every 1 s with Lyrics open). Instead of limiting how many playlists or searches users make, the app follows a per-action API budget (NFR-3): adaptive polling, add-to-main without a full re-sync, a Discover search cap with a disk cache and a 60 s cooldown, a search cache, timeouts, and no long `Retry-After` waits. New milestone v0.6.1. |
| 2026-12-01 | v0.8 milestone of fixes before v1.0: Play/Shuffle could play the previous content of the playback playlist; tap-to-play, add to queue, remove from playlist, Android resync and a playback playlist cover added (FR-11.6–11.10). |
| 2026-12-02 | Last.fm requires a Pro account for API keys since 2026-12-01 (error 33). Replaced by free sources behind a `MusicDataSource` interface: MusicBrainz (artists, genres, links), ListenBrainz (popularity, similar artists, charts; needs a free user token since it answers 401 without one) and Wikipedia (biographies). Similar genres and track descriptions are dropped (C-12). Own parameters now accept any artist or genre (FR-10.5). |
| 2026-12-10 | v2.0 scope after the public v1.0.0 (FR-16 to FR-23, FR-4.8, FR-5.6, FR-5.7, FR-8.3, FR-11.11, NFR-11, NFR-12). Worked as internal versions v1.1–v1.4 (git tag, no GitHub Release); only v2.0.0 is published, with one changelog. It is called 2.0 as a milestone for users, although by SemVer the changes are compatible. |
| 2026-12-10 | **Light mode moves into scope** (was out of scope). Palettes stay seed-based, so light mode is generated with `ColorScheme.fromSeed(brightness: light)` and the palette file format does not change (FR-15). |
| 2026-12-10 | Spotify **Liked Songs** can be the main playlist, as one more option next to the user's playlists (FR-16). Needs scope `user-library-read`. |
| 2026-12-10 | Permanent playlists can be **smart**: they store their filters and get new matching tracks of the main playlist. Only tracks added after the last check, so manual removals stick; removals from main are not propagated. Levels file moves to version 2 and still imports version 1 (FR-17). |
| 2026-12-10 | Queue view built from the app's own round (0 calls), saved locally and recalculated from the current track when the app opens; reading Spotify's real queue is an option, off by default (FR-18). |
| 2026-12-10 | Home screen widget (only the stars of the current track) and level notification are **Android only**: Linux has no standard home screen widgets and Windows 11 widgets need packaging the app does not use. The notification adds level actions, not playback controls, because Spotify already shows its own (FR-21, FR-22). |
| 2026-12-10 | The Statistics page idea is folded into the new Home (top genres and artists, FR-5 data, 0 calls). |
| 2026-12-10 | FR-5.6 saves only the **sort order** per playlist: the author's request named sort fields (name, date added) and left New subplaylist out, which is where filters are chosen. |
| 2026-12-10 | FR-5.2 changed at the author's request: choosing genres and artists together gave only the tracks with both (often none). Genres, artists and albums now add up (OR); level, year and date added still narrow (AND). The provisional playlist name joins the first group with ` + `. |
| 2026-12-11 | Translated messages from ViewModels and repositories come from `AppText.current` (set from the app's locale in `MaterialApp.builder`, English by default) instead of message types mapped in the UI. Simpler, and tests keep their English asserts; a message already on screen keeps its language until it is shown again. Domain validator messages, debug logs and preset palette names stay in English. |
| 2026-12-11 | Loading states use skeletons instead of spinners (NFR-13). Home "Continue" resumes the last round PlayTier started (FR-18.5), so it works only for rounds written to the playback playlist; a Spotify playlist played with Play is not offered. "Recent subplaylists" stays the "Your playlists" grid, already newest first, with one cover each: a mosaic would need the tracks of every playlist (more API calls). |
| 2026-12-11 | A smart playlist stores its source page with the filters (`SmartRule`), because genres, artists and albums add up (OR): "Rock page + artist filter" cannot be written as filters alone. Saved in `app_playlists` (schema 4: `criteria`, `auto_update`, `last_evaluated_at`). Playlists made from another Spotify playlist cannot be smart. The levels file keeps one entry per playlist, with an optional `smart` object. |
| 2026-12-11 | Smart playlists are checked by `SmartPlaylistRepository` after the local library changes (tracks, artists, genres), gathered for 3 s, reading only the database; Spotify is called only to add (1 request per 100 songs). `last_evaluated_at` moves to the `added_at` of the last song judged (Spotify's clock), not to the device's time. A genre rule stops at the first song whose artist has no genres yet, so later songs are not judged early nor added twice. Removing from the main playlist does not remove from smart playlists. The per-playlist on/off switch outside the preview is left for later. |
| 2026-12-11 | Liked Songs as main goes through a `LibrarySource` (`PlaylistSource` or `LikedSongsSource`) inside `LibraryRepository`; it is saved as main playlist id `liked`. Its version is `liked:<total>:<newest added_at>` from `GET /me/tracks?limit=1`; after an add or remove the app reads it again (1 more call) so no full download follows. Songs liked from the app go first, like Spotify's order. A 403 means the session predates the `user-library-read`/`user-library-modify` scopes and asks for a logout and login. Onboarding no longer stops when the user owns no playlists. |
| 2026-12-11 | Smart shuffle (FR-19): suggestions come from one Discover search seeded with the list being shuffled (`DiscoverRepository.similarTo`: up to 5 of its 10 most frequent main artists and 3 of its 5 most frequent genres), not from the whole match cache, which mixed every Discover mode and felt random. `ShuffleSuggestionsRepository` keeps each list's results for 30 min and allows one new search per 60 s; within the cooldown the round is by levels and a notice tells how long to wait. 1 suggestion after every 4 tracks, no repeats in a round. Suggestions are marked in the saved queue (`suggested`); "Not interested" is a list of track ids in `settings` (last 2,000). Saving one uses the existing "Add to main playlist" in Now Playing. |
| 2026-12-13 | Android widget (FR-21) with `home_widget` and a classic `AppWidgetProvider` (RemoteViews), not Jetpack Glance: one small layout does not need Compose. `LevelWidgetRepository` follows the player state the app already receives and the levels in the database, and writes to the widget only when what it shows changes (stars, text, colors); `updatePeriodMillis` is 0. The theme's colors come from `MaterialApp.builder`; the rounded background takes them from Android 12. |
| 2026-12-13 | The widget copies Home's "Now playing" card. The cover is the file the app already cached for Home (`CoverCache`), so the widget does not download anything; the gradient is a small bitmap drawn by the provider, clipped to the rounded corners from Android 12. On Android, the App Remote gives `spotify:image:<id>` instead of a URL; it is turned into `https://i.scdn.co/image/<id>`, which also gives Home, the mini-player and Now Playing their cover on Android. |
| 2026-12-13 | Level notification (FR-22) written in Kotlin with the platform `Notification` API and a method channel, not `flutter_local_notifications`: it needs a custom layout like the widget's, and its buttons must reach the running app, not a background isolate (the level is saved by the app's own database connection, so every stream updates). Stars are text (★/☆) in the system's notification text style, readable on light and dark shades. It is off by default because Android 13+ asks for permission. |
| 2026-12-13 | Four shuffle modes (FR-4.8): the smart shuffle also comes without levels. `smart` keeps its saved name and means "smart by levels"; the new mode is `smartSimple`. The app background (FR-15.7) is stored as a resized base64 JPEG in the settings table, like the playback cover, so it needs no new package or file paths; Scaffolds become transparent and the image sits under the surface color at 82 %. Playlist covers (FR-24) reuse `CoverEncoder` and the upload of the playback cover; the encoder now applies the EXIF rotation of phone photos. |
| 2026-12-13 | Smart shuffle suggestions came from big library artists barely in the list: the genres' artists were taken from the whole main playlist. They now come from the list only, and the 30-minute reuse per list is gone (only within the 60 s cooldown). The Spotify match cache stays: it only maps a song name to its Spotify track and never adds artists. Slow starts (smart shuffle, Discover modes) show a progress bar under the title and a text in the button or card. |
| 2026-12-13 | Update check (FR-23) with GitHub's REST API and no token (60 requests/hour per IP; the app makes one a day). The installed version is `AppInfo.version` instead of adding `package_info_plus`; a test keeps it equal to `pubspec.yaml`. The app only links to the Release; it does not download or install anything. |
| 2026-12-13 | Migrations only add a column if it is missing: drift does not run `onUpgrade` in one transaction, and a Linux test file had the schema 4 columns with `user_version` 2, so `ADD COLUMN` failed on every launch. |
