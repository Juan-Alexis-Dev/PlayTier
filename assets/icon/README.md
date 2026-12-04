# App icon files

Every app icon is generated from these files. After replacing any of them, run `dart run flutter_launcher_icons` (Android, Windows) and `linux/packaging/install.sh` (Linux launcher).

| File | Size | Content | Used for |
|---|---|---|---|
| `logo.svg` | vector | The logo itself, no background. Source for the PNGs below. | Exporting; README |
| `icon.png` | 1024 × 1024 PNG | Full icon: logo on its background, corners already rounded or square. | Windows `.ico`, Linux launcher and window, Android < 8, in-app logo (onboarding, About) |
| `foreground.png` | 1024 × 1024 PNG, transparent | Logo only, centered, inside the middle **~66 %** (about 680 × 680 px). Launchers crop everything outside. | Android 8+ adaptive icon (foreground) |
| `monochrome.png` | 1024 × 1024 PNG, transparent | Same shape as `foreground.png`, in plain white. | Android 13+ themed icons |

The adaptive icon background is a solid color: `adaptive_icon_background` in `flutter_launcher_icons.yaml`.

Rules: original design (nothing like Spotify's logo or green `#1DB954`); readable at 32–48 px; works in one color.

Logo: mint green `#52F5AD` on `#202020`.
