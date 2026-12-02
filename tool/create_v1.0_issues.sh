#!/usr/bin/env bash
# Creates the DOCS issue that closes v0.8 and the issues of v1.0
# (docs/roadmap.md). Needs the GitHub CLI logged in: gh auth status
set -euo pipefail

REPO="Juan-Alexis-Dev/PlayTier"

# Creates the milestone if it does not exist yet (open or closed).
ensure_milestone() {
  local title="$1" description="$2"
  if ! gh api "repos/$REPO/milestones?state=all&per_page=100" --jq '.[].title' \
      | grep -qxF "$title"; then
    gh api "repos/$REPO/milestones" -f title="$title" -f description="$description" >/dev/null
    echo "Milestone created: $title"
  fi
}

issue() {
  local milestone="$1" title="$2" body="$3"
  gh issue create -R "$REPO" --milestone "$milestone" --title "$title" --body "$body"
}

ensure_milestone "v0.8" "Playback and fixes"
ensure_milestone "v1.0" "Polish and release"

# ----------------------------------------------------------------- v0.8

issue "v0.8" "DOCS: actualizar requisitos, arquitectura, roadmap y estado tras la v0.8" "$(cat <<'BODY'
Los docs siguen describiendo Last.fm. Actualizarlos con lo que cambió en la v0.8.

- [ ] `docs/requirements.md`: FR-2.5 (géneros: Spotify → MusicBrainz), FR-10 (Discover con MusicBrainz + ListenBrainz), FR-14 (About con Wikipedia; sin descripción de canción), géneros similares no disponibles; `LISTENBRAINZ_TOKEN` como requisito; decision log: Last.fm exige Pro desde el 2026-12-01.
- [ ] `docs/architecture.md`: `MusicDataSource`, `OpenMusicService`, `ListenBrainzService`, `WikipediaService`, `PlaybackCoverRepository`, `DiscoverParameterRepository`; tablas de servicios y paquetes (`image`).
- [ ] `docs/roadmap.md`: v0.8 cerrada, con los FIX encontrados en la prueba.
- [ ] `docs/project-status.md`: progreso hasta v0.8 y gotchas nuevos (token de ListenBrainz, 1 req/s de MusicBrainz, scope `ugc-image-upload`, pegar archivos en la ruta correcta).

**Hecho cuando:** ningún doc dice que la app usa Last.fm y un chat nuevo puede seguir solo con `project-status.md`.
BODY
)"

# ----------------------------------------------------------------- v1.0

issue "v1.0" "FIX: pasada de bugs en Android, Linux y Windows" "$(cat <<'BODY'
Usar la app normalmente unos días en los 3 dispositivos y corregir lo que aparezca.

- [ ] Lista de bugs encontrados (uno por línea, con plataforma).
- [ ] Cada bug corregido en su rama `fix/…` con test cuando se pueda.

**Hecho cuando:** no queda ningún bug conocido que bloquee el uso diario.
BODY
)"

issue "v1.0" "FEAT: estados de error y vacíos en todas las pantallas" "$(cat <<'BODY'
Cada pantalla muestra un mensaje claro y, si aplica, un botón (Retry, abrir Spotify, Settings).

- [ ] Sin dispositivo de Spotify activo.
- [ ] Sin red (Spotify, MusicBrainz, ListenBrainz, Wikipedia, LRCLIB).
- [ ] 429 / límite de peticiones (qué servicio y que espere).
- [ ] Playlist vacía, filtro sin resultados, Liked vacío, búsqueda sin resultados.
- [ ] Token de ListenBrainz inválido (401) en Discover.
- [ ] Sesión de Spotify expirada.
- [ ] Widgets compartidos: `empty_state.dart`, `error_view.dart`, `loading_view.dart`.

**Hecho cuando:** ninguna pantalla se queda en blanco o con un spinner infinito ante un error.
BODY
)"

issue "v1.0" "PERF: filtros y shuffle en menos de 200 ms con 2,000 canciones y presupuesto de API" "$(cat <<'BODY'
- [ ] Medir `FilterEngine`, `SortEngine`, `FacetCounter` y `WeightedShuffle` con 2,000 canciones (test o `tool/benchmark.dart`).
- [ ] Optimizar lo que pase de 200 ms (NFR del requisito de rendimiento).
- [ ] Medir con el contador de peticiones una hora de uso en escritorio y una corrida de cada modo de Discover (NFR-3).
- [ ] Anotar los números en `docs/testing/v1.0.md`.

**Hecho cuando:** filtros y shuffle < 200 ms con 2,000 canciones y el uso de API está dentro del presupuesto.
BODY
)"

issue "v1.0" "FEAT: accesibilidad (tamaños de texto, contraste y tooltips)" "$(cat <<'BODY'
- [ ] Probar con texto grande (Android: tamaño de fuente máximo) sin desbordes.
- [ ] Contraste suficiente en las 5 paletas y en las importadas (`PaletteValidator`).
- [ ] Tooltip / `semanticLabel` en todos los botones de ícono.
- [ ] Áreas táctiles de al menos 48 px.

**Hecho cuando:** la app se puede usar con texto grande y todos los íconos tienen descripción.
BODY
)"

issue "v1.0" "FEAT: nombre final, logo e íconos de la app (Q-3)" "$(cat <<'BODY'
- [ ] Confirmar el nombre "PlayTier" (Q-3 en requirements).
- [ ] Logo original (sin parecerse al de Spotify).
- [ ] Íconos: Android (adaptive icon), Linux (`.desktop` + PNG), Windows (`.ico`), p. ej. con `flutter_launcher_icons`.
- [ ] Nombre visible correcto en las 3 plataformas (título de ventana, launcher).

**Hecho cuando:** la app se ve con su nombre e ícono en Android, Linux y Windows.
BODY
)"

issue "v1.0" "DOCS: README final con guía de configuración" "$(cat <<'BODY'
- [ ] Descripción, capturas y GIFs (teléfono y escritorio).
- [ ] Funciones principales.
- [ ] Resumen de la arquitectura (enlace a `docs/architecture.md`).
- [ ] Guía de configuración: app de Spotify Developer, redirect URIs, Premium, límite de 5 usuarios y cuota compartida de Development Mode, **token gratis de ListenBrainz**, `config.json` de ejemplo.
- [ ] Formatos de archivo: paletas y archivo de niveles.
- [ ] Atribuciones: Spotify, MusicBrainz, ListenBrainz, Wikipedia (CC BY-SA), LRCLIB.
- [ ] Licencia MIT.
- [ ] `config.example.json` en el repo.

**Hecho cuando:** otra persona con Premium puede instalar y configurar la app solo con el README.
BODY
)"

issue "v1.0" "FEAT: builds de Android (APK), Linux (tar.gz o AppImage) y Windows (zip)" "$(cat <<'BODY'
- [ ] Android: firma de release (keystore fuera del repo) y `flutter build apk --release`.
- [ ] Linux: `flutter build linux --release` empaquetado como tar.gz (o AppImage).
- [ ] Windows: `flutter build windows --release` comprimido en zip.
- [ ] Opcional: workflow de GitHub Actions que construya los 3 al crear un tag `v*`.
- [ ] Probar que cada build abre y hace login en un equipo limpio.

**Hecho cuando:** existen los 3 archivos listos para subir a la Release.
BODY
)"

issue "v1.0" "TEST: probar la v1.0 en Android, Linux y Windows" "$(cat <<'BODY'
Checklist en `docs/testing/v1.0.md` (mismo formato que `v0.8.md`) con los builds de release:

- [ ] Instalación desde cero siguiendo el README.
- [ ] Flujo completo: login, onboarding, filtros, shuffle, niveles, Genres/Artists, Search, Discover, About, letras, Settings.
- [ ] Estados de error y vacíos.
- [ ] Rendimiento y presupuesto de API.
- [ ] Accesibilidad.

**Hecho cuando:** todo en O en las 3 plataformas.
BODY
)"

issue "v1.0" "DOCS: GitHub Release v1.0.0 con builds y changelog" "$(cat <<'BODY'
- [ ] `CHANGELOG.md` con los cambios de v0.1 a v1.0.
- [ ] Versión 1.0.0 en `pubspec.yaml` y `lib/app/app_info.dart`.
- [ ] Tag `v1.0.0` y GitHub Release con el APK, el tar.gz/AppImage y el zip.
- [ ] Quitar el badge "work in progress" del README.

**Hecho cuando:** la Release pública está publicada con los 3 builds.
BODY
)"

issue "v1.0" "DOCS: fijar el repositorio en GitHub y agregarlo a LinkedIn y al CV" "$(cat <<'BODY'
- [ ] Repositorio fijado en el perfil de GitHub (Juan-Alexis-Dev), con descripción y topics (flutter, spotify, dart, mvvm…).
- [ ] Proyecto en LinkedIn (sección Proyectos) con enlace y capturas.
- [ ] Proyecto en el CV (formato Harvard): qué hace, tecnologías y resultados.

**Hecho cuando:** el proyecto aparece en GitHub, LinkedIn y el CV.
BODY
)"

echo "Done: 1 issue for v0.8 and 9 issues for v1.0."
