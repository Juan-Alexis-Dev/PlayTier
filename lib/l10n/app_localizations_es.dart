// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonRemove => 'Quitar';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonBack => 'Atrás';

  @override
  String get commonNext => 'Siguiente';

  @override
  String get commonSkip => 'Omitir';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get commonRefresh => 'Actualizar';

  @override
  String trackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0';
  }

  @override
  String get moreOptions => 'Más opciones';

  @override
  String get addMusic => 'Agregar música';

  @override
  String get addToQueue => 'Agregar a la cola';

  @override
  String get likeLevel => 'Nivel';

  @override
  String levelN(int level) {
    return 'Nivel $level';
  }

  @override
  String get notInMainNoLevel =>
      'No está en tu playlist principal, así que no tiene nivel.';

  @override
  String get clearFilters => 'Quitar filtros';

  @override
  String get playlistOrder => 'Orden de la playlist';

  @override
  String get playAction => 'Reproducir';

  @override
  String get pause => 'Pausa';

  @override
  String get previous => 'Anterior';

  @override
  String get queue => 'Cola';

  @override
  String get nowPlaying => 'Reproduciendo';

  @override
  String get navHome => 'Inicio';

  @override
  String get navSearch => 'Buscar';

  @override
  String get navGenres => 'Géneros';

  @override
  String get navArtists => 'Artistas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get homeYourPlaylists => 'Tus playlists';

  @override
  String get homeLiked => 'Favoritas';

  @override
  String homeLikedSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 · niveles 2–5';
  }

  @override
  String get homeEmptyPlaylists =>
      'Aquí aparecerán las playlists que crees con PlayTier.';

  @override
  String get playlistShowPlaying => 'Ir a la canción que suena';

  @override
  String get playlistCheckChanges => 'Buscar cambios';

  @override
  String get playlistKindPlaylist => 'Playlist';

  @override
  String get playlistKindGenre => 'Género';

  @override
  String get playlistKindArtist => 'Artista';

  @override
  String get playlistAddedToQueue => 'Agregada a la cola.';

  @override
  String playlistRemovedFrom(String name) {
    return 'Se quitó de $name.';
  }

  @override
  String get playlistRemoveMainTitle => '¿Quitar de la playlist principal?';

  @override
  String playlistRemoveMainBody(String track) {
    return '\"$track\" se quitará de tu playlist principal en Spotify y de sus playlists de género y artista, y se perderá su nivel.';
  }

  @override
  String get playlistEmptyLevelsHidden =>
      'Todos los niveles están ocultos. Activa uno arriba.';

  @override
  String get playlistEmptyNoMatch =>
      'Ninguna canción coincide con estos filtros.';

  @override
  String get playlistEmptyLiked =>
      'Aún no hay favoritas. Dale 2 o más estrellas a una canción en Reproduciendo o desde sus opciones.';

  @override
  String get playlistEmptyVirtual =>
      'Ya no quedan canciones aquí. Se quitaron de la playlist principal.';

  @override
  String get playlistEmptyNoTracks =>
      'Esta playlist aún no tiene canciones reproducibles.';

  @override
  String playlistHeaderSubtitle(int count, String duration) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$_temp0 · $duration';
  }

  @override
  String get shuffleNormal => 'Aleatorio';

  @override
  String get shuffleByLevels => 'Aleatorio por niveles';

  @override
  String get shuffleNormalDescription => 'Aleatorio: cada canción una vez';

  @override
  String get shuffleByLevelsDescription =>
      'Aleatorio por niveles: ★N suena N veces';

  @override
  String get shuffleMode => 'Modo aleatorio';

  @override
  String get sort => 'Ordenar';

  @override
  String get newSubplaylist => 'Nueva subplaylist';

  @override
  String filtersShownOfTotal(int shown, int total) {
    return '$shown de $total canciones';
  }

  @override
  String filtersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filtros',
      one: '1 filtro',
    );
    return '$_temp0';
  }

  @override
  String get createPlaylist => 'Crear playlist';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get sortDateAdded => 'Fecha añadida';

  @override
  String get sortTitle => 'Título';

  @override
  String get sortArtist => 'Artista';

  @override
  String get sortAlbum => 'Álbum';

  @override
  String get sortDuration => 'Duración';

  @override
  String get removeFromPlaylist => 'Quitar de la playlist';

  @override
  String get nowPlayingNothing =>
      'No suena nada. Abre Spotify en un dispositivo o reproduce una playlist desde PlayTier.';

  @override
  String get openSpotify => 'Abrir Spotify';

  @override
  String get playingFrom => 'Reproduciendo desde';

  @override
  String get openInSpotify => 'Abrir en Spotify';

  @override
  String get nowPlayingNotInMain =>
      'No está en tu playlist principal, así que aún no tiene nivel.';

  @override
  String get addToMain => 'Agregar a la playlist principal';

  @override
  String get addedToMainWaiting =>
      'Se agregó a tu playlist principal. Las estrellas se activan en un momento.';

  @override
  String get added => 'Agregada';

  @override
  String get lyrics => 'Letra';

  @override
  String get about => 'Acerca de';

  @override
  String get chooseDevice => 'Elegir dispositivo';

  @override
  String get repeatOff => 'Repetir: no';

  @override
  String get repeatPlaylist => 'Repetir: playlist';

  @override
  String get repeatTrack => 'Repetir: canción';

  @override
  String get queueNextInQueue => 'Siguiente en la cola';

  @override
  String get queueEmpty =>
      'Aún no hay nada. Reproduce una lista en PlayTier, en orden o en aleatorio, para ver lo que sigue.';

  @override
  String get queueLost =>
      'Suena algo que PlayTier no inició, así que no se sabe qué sigue. La cola vuelve cuando suene otra vez la lista que inició PlayTier.';

  @override
  String queueNextFrom(String name) {
    return 'Siguiente de $name';
  }

  @override
  String get queueCannotJump =>
      'Se inició con Reproducir: para empezar desde otra canción, tócala en la playlist.';

  @override
  String get queueLastTrack => 'Esta es la última canción de la lista.';

  @override
  String onboardingStep(int step, int total) {
    return 'Paso $step de $total';
  }

  @override
  String get onboardingWelcome => 'Te damos la bienvenida a PlayTier';

  @override
  String get onboardingLoggedOut =>
      'No tienes sesión en Spotify (cerraste sesión o expiró). Vuelve a iniciar sesión para continuar: tus niveles y playlists siguen aquí.';

  @override
  String get onboardingLoginPrompt =>
      'Inicia sesión con tu cuenta de Spotify Premium para empezar.';

  @override
  String get onboardingLogin => 'Iniciar sesión con Spotify';

  @override
  String get onboardingFinishInBrowser =>
      'Termina de iniciar sesión en tu navegador…';

  @override
  String get onboardingChangeKeys => 'Cambiar claves de API';

  @override
  String onboardingContinueWithout(String name) {
    return '¿Continuar sin $name?';
  }

  @override
  String get onboardingAddNow => 'Agregarla ahora';

  @override
  String onboardingApiIntro(int index, int count) {
    return 'API $index de $count: PlayTier usa tus propias claves, una pantalla por API. Puedes cambiarlas después en Ajustes → Claves de API.';
  }

  @override
  String get onboardingSaveAndContinue => 'Guardar y continuar';

  @override
  String get onboardingMainTitle => 'Elige tu playlist principal';

  @override
  String get onboardingMainSubtitle =>
      'La playlist de Spotify que tiene toda tu música.';

  @override
  String get onboardingHomeTitle => '¿Qué debe mostrar Inicio?';

  @override
  String get onboardingHomeSubtitle =>
      'En \"Tus playlists\". Puedes cambiarlo después en Ajustes.';

  @override
  String get onboardingHomeAppOnly => 'Solo playlists de PlayTier';

  @override
  String get onboardingHomeAppOnlySubtitle =>
      'Las playlists que creas con esta app.';

  @override
  String get onboardingHomeAll => 'También mis playlists de Spotify';

  @override
  String get onboardingHomeAllSubtitle =>
      'También tus otras playlists de Spotify.';

  @override
  String get onboardingPaletteTitle => 'Elige una paleta de colores';

  @override
  String get onboardingPaletteSubtitle =>
      'La app cambia de color al instante. Puedes cambiarla después.';

  @override
  String get onboardingFinish => 'Terminar';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get languageSystem => 'Sistema';

  @override
  String errorRateLimited(String service) {
    return '$service está limitando las peticiones en este momento. Espera unos minutos y vuelve a intentarlo.';
  }

  @override
  String get errorNetwork =>
      'No se pudo conectar con el servidor. Revisa tu conexión a internet y vuelve a intentarlo.';

  @override
  String get errorSessionExpired =>
      'Tu sesión de Spotify expiró. Cierra sesión y vuelve a iniciarla en Ajustes.';

  @override
  String get errorListenBrainzToken =>
      'ListenBrainz rechazó tu token. Vuelve a pegarlo en Ajustes → Claves de API (listenbrainz.org → Settings → User token).';

  @override
  String get errorPlaybackFailed => 'No se pudo iniciar la reproducción.';

  @override
  String get errorNoDevice =>
      'No hay un dispositivo de Spotify activo. Abre Spotify y vuelve a intentarlo.';

  @override
  String get errorSpotifyAppUnavailable =>
      'No se pudo conectar con la app de Spotify. Ábrela y vuelve a intentarlo.';

  @override
  String get errorPremiumRequired =>
      'Spotify rechazó la petición. Se necesita una cuenta Premium.';

  @override
  String get errorPlaybackRejected =>
      'Spotify rechazó la petición. Asegúrate de que Spotify esté abierto en ese dispositivo y vuelve a intentarlo.';

  @override
  String likeLevelOfMax(int level, int max) {
    return 'Nivel $level de $max';
  }

  @override
  String get paused => 'En pausa';

  @override
  String get playtierLogo => 'Logo de PlayTier';

  @override
  String get apiSpotifyTitle => 'Client ID de Spotify';

  @override
  String get apiSpotifyPurpose =>
      'PlayTier inicia sesión y controla Spotify a través de tu propia app de desarrollador de Spotify. Es gratis y solo la configuras una vez. Se necesita una cuenta Spotify Premium.';

  @override
  String get apiSpotifyEffort =>
      'Configuración extra: unos 5 minutos en el Spotify Developer Dashboard y luego iniciar sesión desde PlayTier.';

  @override
  String get apiSpotifyUrlLabel => 'Abrir el Spotify Developer Dashboard';

  @override
  String get apiSpotifyStep1 =>
      'Inicia sesión en el Dashboard con tu cuenta de Spotify y toca \"Create app\". Sirve cualquier nombre y descripción (por ejemplo, \"PlayTier\").';

  @override
  String get apiSpotifyStep2 =>
      'En \"Which API/SDKs are you planning to use?\" marca Web API y Android.';

  @override
  String get apiSpotifyStep3 =>
      'Agrega estas tres Redirect URIs, tal como están escritas:';

  @override
  String get apiSpotifyStep4 =>
      'Solo si usas Android: en \"Android packages\" agrega el nombre del paquete y el SHA-1 de la versión de PlayTier:';

  @override
  String get apiSpotifyStep5 =>
      'Guarda, abre \"User Management\" y agrega el nombre y el correo de tu cuenta de Spotify (y de cualquier otra persona que vaya a usar tu app, hasta 5).';

  @override
  String get apiSpotifyStep6 =>
      'Copia el Client ID de \"Basic Information\" y pégalo abajo. No se necesita el Client Secret.';

  @override
  String get apiCopyDesktop => 'Linux y Windows';

  @override
  String get apiCopyPackage => 'Nombre del paquete';

  @override
  String get apiSpotifyFieldHint => '32 letras y números';

  @override
  String get apiListenBrainzTitle => 'Token de ListenBrainz';

  @override
  String get apiListenBrainzPurpose =>
      'Descubrir usa ListenBrainz para encontrar música nueva de tus artistas y géneros, música que te podría gustar y música fuera de tu gusto habitual.';

  @override
  String get apiListenBrainzEffort =>
      'Solo iniciar sesión: crea una cuenta gratis (o inicia sesión) y copia tu token. No hace falta nada más.';

  @override
  String get apiListenBrainzUrlLabel => 'Abrir los ajustes de ListenBrainz';

  @override
  String get apiListenBrainzStep1 =>
      'Inicia sesión en listenbrainz.org (usa una cuenta gratis de MusicBrainz; crea una si no tienes).';

  @override
  String get apiListenBrainzStep2 => 'Abre Settings y copia tu \"User token\".';

  @override
  String get apiListenBrainzStep3 => 'Pégalo abajo.';

  @override
  String get apiListenBrainzFieldHint =>
      'Pega tu token de usuario de ListenBrainz';

  @override
  String get apiListenBrainzMissing =>
      'Sin un token, Descubrir no está disponible (Música nueva de tus artistas, de tus géneros, Música que te podría gustar, Música para probar y tus propios artistas y géneros). Todo lo demás funciona, y puedes agregarlo después en Ajustes → Claves de API.';

  @override
  String get apiKeySaveFailed =>
      'No se pudo guardar la clave. Vuelve a intentarlo.';

  @override
  String get apiKeyInvalidClientId =>
      'Esto no es un Client ID: tiene 32 letras y números (0–9, a–f). Cópialo de tu app en el Spotify Dashboard.';

  @override
  String get apiKeyTokenEmpty => 'Primero pega tu token de ListenBrainz.';

  @override
  String get apiKeyTokenRejected =>
      'ListenBrainz no aceptó este token. Vuelve a copiarlo de listenbrainz.org → Settings → User token.';

  @override
  String get apiKeyChangeAppTitle => '¿Usar otra app de Spotify?';

  @override
  String get apiKeyChangeAppBody =>
      'Tu sesión pertenece al Client ID actual, así que se cerrará y tendrás que volver a iniciarla. Tus niveles y playlists se quedan en este dispositivo.';

  @override
  String get apiKeySaveAndLogOut => 'Guardar y cerrar sesión';

  @override
  String apiKeySaved(String title) {
    return '$title guardado';
  }

  @override
  String apiKeyRemoved(String title, String service) {
    return '$title quitado. Las funciones de $service están desactivadas.';
  }

  @override
  String missingApiTitle(String feature, String title) {
    return '$feature necesita $title';
  }

  @override
  String get notNow => 'Ahora no';

  @override
  String missingApiAdd(String service) {
    return 'Agregar clave de $service';
  }

  @override
  String get apiKeyRequired => 'Obligatoria';

  @override
  String get apiKeyOptional => 'Opcional';

  @override
  String get apiKeyRequiredNotSet => 'Obligatoria · sin configurar';

  @override
  String apiKeyOptionalNotSet(String service) {
    return 'Opcional · sin configurar: las funciones de $service están desactivadas';
  }

  @override
  String get commonSave => 'Guardar';

  @override
  String get showToken => 'Mostrar token';

  @override
  String get hideToken => 'Ocultar token';

  @override
  String copiedValue(String label) {
    return '$label copiado';
  }

  @override
  String copyValue(String label) {
    return 'Copiar $label';
  }

  @override
  String get settingsApiKeys => 'Claves de API';

  @override
  String get settingsLikeLevels => 'Niveles';

  @override
  String get settingsPlaybackCover => 'Portada de reproducción';

  @override
  String get settingsPalette => 'Paleta';

  @override
  String get settingsLyrics => 'Letras';

  @override
  String get settingsShowLyrics => 'Mostrar letras';

  @override
  String get settingsShowLyricsSubtitle =>
      'Botón Letra en Reproduciendo (letras sincronizadas de LRCLIB).';

  @override
  String get aboutUseSpotify =>
      'Tus playlists, datos de canciones y reproducción';

  @override
  String get aboutUseMusicBrainz => 'Géneros, búsqueda de artistas y enlaces';

  @override
  String get aboutUseListenBrainz => 'Descubrir: música popular y similar';

  @override
  String get aboutUseWikipedia => 'Biografías de artistas (CC BY-SA)';

  @override
  String get aboutUseLrcLib => 'Letras sincronizadas';

  @override
  String get aboutNotAffiliated =>
      'Sin relación con Spotify ni respaldada por Spotify.';

  @override
  String aboutApp(String name, String version) {
    return 'Acerca de $name $version';
  }

  @override
  String get aboutSourceCode => 'Código fuente';

  @override
  String aboutDataFrom(String source) {
    return 'Datos de $source';
  }

  @override
  String get settingsLibrary => 'Biblioteca';

  @override
  String get settingsMainPlaylist => 'Playlist principal';

  @override
  String get settingsNotSelected => 'Sin elegir';

  @override
  String get settingsShowSpotifyPlaylists =>
      'Mostrar mis otras playlists de Spotify en Inicio';

  @override
  String get settingsShowSpotifyPlaylistsSubtitle =>
      'Desactivado: solo las playlists creadas con PlayTier';

  @override
  String get settingsSyncNow => 'Sincronizar ahora';

  @override
  String settingsLastSync(String date) {
    return 'Última sincronización: $date';
  }

  @override
  String get settingsNever => 'nunca';

  @override
  String get settingsAccount => 'Cuenta';

  @override
  String get settingsLogOutSpotify => 'Cerrar sesión de Spotify';

  @override
  String get settingsLogOutSubtitle =>
      'Los niveles y ajustes se quedan en este dispositivo';

  @override
  String get errorLoadPlaylists => 'No se pudieron cargar tus playlists.';

  @override
  String settingsUseAsMainTitle(String name) {
    return '¿Usar \"$name\" como playlist principal?';
  }

  @override
  String get settingsUseAsMainBody =>
      'Las canciones que no estén en ella salen de PlayTier y se borran sus niveles. Exporta tus niveles antes si podrías volver.';

  @override
  String get settingsChange => 'Cambiar';

  @override
  String get settingsLogOutTitle => '¿Cerrar sesión?';

  @override
  String get settingsLogOutBody =>
      'Tendrás que volver a iniciar sesión en Spotify. Tus niveles, playlists y ajustes se quedan en este dispositivo.';

  @override
  String get settingsLogOut => 'Cerrar sesión';

  @override
  String get levelsExport => 'Exportar niveles';

  @override
  String get levelsExportSubtitle =>
      'Niveles 2–5 y playlists permanentes, para copiarlos a otro dispositivo';

  @override
  String get levelsImport => 'Importar niveles';

  @override
  String get levelsImportSubtitle =>
      'Reemplaza los niveles de este dispositivo';

  @override
  String get levelsImportTitle => '¿Importar niveles?';

  @override
  String get levelsReplace => 'Reemplazar niveles';

  @override
  String get levelsFile => 'Archivo de niveles';

  @override
  String get commonOk => 'Aceptar';

  @override
  String get paletteImport => 'Importar paleta';

  @override
  String get paletteImportSubtitle => 'Desde un archivo JSON';

  @override
  String get paletteImported => 'Importada';

  @override
  String get paletteBuiltIn => 'Incluida';

  @override
  String get commonExport => 'Exportar';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get paletteFile => 'Archivo de paleta';

  @override
  String get coverImport => 'Importar portada';

  @override
  String get coverCustom => 'Tu imagen (JPEG o PNG)';

  @override
  String get coverDefault =>
      'Portada predeterminada · JPEG o PNG, recortada en cuadrado';

  @override
  String get coverUseDefault => 'Usar la portada predeterminada';

  @override
  String savedTo(String path) {
    return 'Guardado en $path';
  }

  @override
  String levelsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Niveles importados: $_temp0.';
  }

  @override
  String levelsPlaylistsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists agregadas.',
      one: '1 playlist agregada.',
    );
    return '$_temp0';
  }

  @override
  String levelsFileFrom(String date) {
    return 'Archivo del $date.';
  }

  @override
  String levelsWillGetLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones recibirán su nivel.',
      one: '1 canción recibirá su nivel.',
    );
    return '$_temp0';
  }

  @override
  String levelsSkippedTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no están en tu playlist principal (se omiten).',
      one: '1 canción no está en tu playlist principal (se omite).',
    );
    return '$_temp0';
  }

  @override
  String get levelsOthersToOne =>
      'Todas las demás canciones vuelven al nivel 1.';

  @override
  String get levelsPlaylistsUnchecked =>
      'No se pudieron revisar las playlists permanentes (sin conexión): solo se importarán los niveles.';

  @override
  String levelsPlaylistsToAdd(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se agregarán $count playlists permanentes: $names.',
      one: 'Se agregará 1 playlist permanente: $names.',
    );
    return '$_temp0';
  }

  @override
  String levelsPlaylistsKnown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists permanentes ya están en PlayTier.',
      one: '1 playlist permanente ya está en PlayTier.',
    );
    return '$_temp0';
  }

  @override
  String levelsPlaylistsMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists permanentes ya no están en Spotify (se omiten).',
      one: '1 playlist permanente ya no está en Spotify (se omite).',
    );
    return '$_temp0';
  }

  @override
  String get levelsError => 'Algo salió mal con los niveles.';

  @override
  String get syncAlready => 'Ya se está sincronizando.';

  @override
  String get syncMainDone => 'Playlist principal sincronizada.';

  @override
  String syncMainChanged(String name) {
    return 'Playlist principal: $name.';
  }

  @override
  String get errorSync => 'No se pudo sincronizar con Spotify.';

  @override
  String get coverUpdated => 'Portada actualizada.';

  @override
  String get coverRestored => 'Se restauró la portada predeterminada.';

  @override
  String get coverInvalid => 'Elige una imagen JPEG o PNG.';

  @override
  String get coverNeedsLogin =>
      'Guardada. Cierra sesión y vuelve a iniciarla para que PlayTier pueda cambiar la portada en Spotify.';

  @override
  String get coverUploadLater =>
      'Guardada. Se subirá la próxima vez que reproduzcas algo.';

  @override
  String paletteImportedMessage(String name) {
    return 'Se importó la paleta \"$name\".';
  }

  @override
  String get paletteDeleteFailed => 'No se pudo eliminar la paleta.';

  @override
  String get paletteImportFailed => 'No se pudo importar la paleta.';

  @override
  String get paletteExportFailed => 'No se pudo exportar la paleta.';

  @override
  String get fileTooLarge => 'El archivo es demasiado grande.';

  @override
  String get fileNotText => 'El archivo no es de texto.';

  @override
  String get fileIoError => 'No se pudo leer ni guardar el archivo.';

  @override
  String get paletteExport => 'Exportar paleta';

  @override
  String get paletteNotJson => 'El archivo no es un JSON válido.';

  @override
  String paletteBuiltInName(String name) {
    return '\"$name\" es una paleta incluida. Cámbiale el nombre en el archivo.';
  }

  @override
  String get coverChooseImage => 'Elige una imagen de portada';

  @override
  String get filtersTitle => 'Filtros';

  @override
  String get commonClear => 'Quitar';

  @override
  String get filtersAlbums => 'Álbumes';

  @override
  String filtersNoMatchQuery(String query) {
    return 'Ningún género, artista o álbum coincide con \"$query\".';
  }

  @override
  String get filtersReleaseYear => 'Año de lanzamiento';

  @override
  String get filtersNoTracks => 'Ninguna canción coincide';

  @override
  String filtersShowTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count canciones',
      one: 'Mostrar 1 canción',
    );
    return '$_temp0';
  }

  @override
  String get filtersSearchHint => 'Buscar géneros, artistas, álbumes';

  @override
  String get filtersClearSearch => 'Borrar búsqueda';

  @override
  String get filtersShowLess => 'Mostrar menos';

  @override
  String filtersShowAll(int count) {
    return 'Mostrar todo ($count)';
  }

  @override
  String get filtersAnyYear => 'Cualquier año';

  @override
  String get filtersAnyTime => 'Cualquier fecha';

  @override
  String get filtersClearDateAdded => 'Quitar fecha añadida';

  @override
  String previewPlaying(String name) {
    return 'Reproduciendo \"$name\" en Spotify.';
  }

  @override
  String previewSaved(String name) {
    return 'Se guardó \"$name\" en tu Spotify.';
  }

  @override
  String removedTrack(String name) {
    return 'Se quitó \"$name\".';
  }

  @override
  String get undo => 'Deshacer';

  @override
  String get previewTitle => 'Nueva playlist';

  @override
  String get previewName => 'Nombre';

  @override
  String get previewNoTracks => 'Ya no quedan canciones.';

  @override
  String get previewTemporary => 'Temporal';

  @override
  String get previewPermanent => 'Permanente';

  @override
  String get previewCreateFailed => 'No se pudo crear la playlist en Spotify.';

  @override
  String get browseSearchGenres => 'Buscar géneros';

  @override
  String get browseSearchArtists => 'Buscar artistas';

  @override
  String get browseNoGenres =>
      'Aún no hay géneros. Aparecen después de sincronizar tu playlist principal desde Inicio.';

  @override
  String get browseNoArtists =>
      'Aún no hay artistas. Aparecen después de sincronizar tu playlist principal desde Inicio.';

  @override
  String browseNoGenresMatch(String query) {
    return 'Ningún género coincide con \"$query\".';
  }

  @override
  String browseNoArtistsMatch(String query) {
    return 'Ningún artista coincide con \"$query\".';
  }

  @override
  String get browseLoadFailed => 'No se pudo cargar esta página.';

  @override
  String get lyricsBack => 'Volver a la canción';

  @override
  String get lyricsNothingPlaying =>
      'No suena nada. Reproduce una canción para ver su letra.';

  @override
  String get lyricsNone => 'No hay letra disponible';

  @override
  String get lyricsFromLrcLib => 'Letra de LRCLIB';

  @override
  String get lyricsLoadFailed => 'No se pudo cargar la letra.';

  @override
  String get aboutTheTrack => 'Sobre la canción';

  @override
  String aboutTheArtist(String name) {
    return 'Sobre $name';
  }

  @override
  String get aboutArtistFallback => 'el artista';

  @override
  String get aboutNoDescription =>
      'No se encontró una descripción de esta canción ni del artista.';

  @override
  String get readMoreWikipedia => 'Leer más en Wikipedia';

  @override
  String get moreOnMusicBrainz => 'Más en MusicBrainz';

  @override
  String get readMore => 'Leer más';

  @override
  String get aboutDetails => 'Detalles';

  @override
  String get aboutReleased => 'Lanzamiento';

  @override
  String get aboutLoadFailed =>
      'No se pudo cargar la información de la canción.';

  @override
  String get devicePlayOn => 'Reproducir en';

  @override
  String get deviceNone =>
      'No se encontraron dispositivos. Abre Spotify en el dispositivo que quieras usar y actualiza.';

  @override
  String get devicePlayingNow => 'Reproduciendo ahora';

  @override
  String get errorSaveLevel => 'No se pudo guardar el nivel.';

  @override
  String get errorAddToMain =>
      'No se pudo agregar la canción a la playlist principal.';

  @override
  String showingSavedData(String reason) {
    return '$reason Se muestran los datos guardados.';
  }

  @override
  String get errorRemoveTrack => 'No se pudo quitar la canción.';

  @override
  String get errorLoadPlaylist =>
      'No se pudo cargar esta playlist desde Spotify.';

  @override
  String get onboardingLoginFailed =>
      'No se pudo iniciar sesión. Vuelve a intentarlo.';

  @override
  String get onboardingSaveFailed => 'No se pudieron guardar tus elecciones.';

  @override
  String get discoverFromArtistsTitle => 'Música nueva de tus artistas';

  @override
  String get discoverFromArtistsDescription =>
      'Canciones populares de tus artistas que aún no tienes.';

  @override
  String get discoverFromGenresTitle => 'Música nueva de tus géneros';

  @override
  String get discoverFromGenresDescription =>
      'Canciones de los géneros que más escuchas.';

  @override
  String get discoverYouCouldLikeTitle => 'Música que te podría gustar';

  @override
  String get discoverYouCouldLikeDescription =>
      'Artistas y canciones parecidos, dentro de tu gusto.';

  @override
  String get discoverToTryTitle => 'Música para probar';

  @override
  String get discoverToTryDescription =>
      'Música popular fuera de tus géneros de siempre.';

  @override
  String get discoverCustomTitle => 'Parámetros propios';

  @override
  String get discoverCustomDescription =>
      'Elige artistas o géneros para descubrir a partir de ellos.';

  @override
  String get discoverComingSoon => 'Próximamente';

  @override
  String get discoverFeature => 'Descubrir';

  @override
  String get discoverButton => 'Descubrir';

  @override
  String get discoverWantNew => '¿Quieres música nueva? Prueba estas opciones:';

  @override
  String get discoverNeedsToken =>
      'Descubrir necesita un token gratuito de ListenBrainz.';

  @override
  String get discoverWorksWithout =>
      'La búsqueda y todas las demás funciones sirven sin él.';

  @override
  String get commonAdd => 'Agregar';

  @override
  String get discoverError =>
      'No se pudieron obtener sugerencias. Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get discoverEmpty =>
      'No se encontraron canciones nuevas. Prueba otra opción.';

  @override
  String get discoverAnyParameter => 'Agrega cualquier artista o género';

  @override
  String get paramArtist => 'Artista';

  @override
  String get paramGenre => 'Género';

  @override
  String get searchDiscoverTitle => 'Buscar y descubrir';

  @override
  String get searchHint => 'Busca canciones, artistas o álbumes';

  @override
  String get searchInThisPlaylist => 'En esta playlist';

  @override
  String get searchInMainPlaylist => 'En la playlist principal';

  @override
  String get searchAddToThis => 'Agregar a esta playlist';

  @override
  String get searchAddToMain => 'Agregar a la playlist principal';

  @override
  String get searchLoadMore => 'Cargar más';

  @override
  String get searchHintTarget =>
      'Busca en Spotify canciones para agregar a esta playlist.';

  @override
  String get searchHintMain => 'Busca en Spotify por canción, artista o álbum.';

  @override
  String get searchFailed =>
      'La búsqueda falló. Revisa tu conexión y vuelve a intentarlo.';

  @override
  String get searchAddToPlaylistFailed =>
      'No se pudo agregar la canción a esta playlist. Vuelve a intentarlo.';

  @override
  String get searchAddedNotMain =>
      'Se agregó a esta playlist, pero no a la playlist principal.';

  @override
  String get searchAddFailed =>
      'No se pudo agregar la canción. Vuelve a intentarlo.';

  @override
  String discoverWait(int seconds) {
    return 'Vuelve a intentarlo en $seconds s';
  }

  @override
  String discoverButtonWait(int seconds) {
    return 'Descubrir ($seconds s)';
  }

  @override
  String discoverUpTo(int count) {
    return 'Hasta $count artistas o géneros';
  }

  @override
  String removeItem(String name) {
    return 'Quitar $name';
  }

  @override
  String addToTarget(String name) {
    return 'Agregar a $name';
  }

  @override
  String searchTypeMore(int count) {
    return 'Escribe al menos $count caracteres.';
  }

  @override
  String searchNoResults(String query) {
    return 'Sin resultados para \"$query\".';
  }

  @override
  String searchAddedToMain(String name) {
    return 'Se agregó \"$name\" a tu playlist principal.';
  }

  @override
  String searchAddedTo(String name, String playlist) {
    return 'Se agregó \"$name\" a \"$playlist\".';
  }

  @override
  String get settingsThemeMode => 'Modo';

  @override
  String get themeModeSystem => 'Sistema';

  @override
  String get themeModeLight => 'Claro';

  @override
  String get themeModeDark => 'Oscuro';

  @override
  String get loading => 'Cargando';

  @override
  String get homeContinue => 'Continuar';

  @override
  String homeFrom(String name) {
    return 'De $name';
  }

  @override
  String get homeSummaryTitle => 'Tu playlist principal';

  @override
  String get homeTopGenres => 'Géneros principales';

  @override
  String get homeTopArtists => 'Artistas principales';

  @override
  String get previewAutoUpdate => 'Agregar canciones nuevas automáticamente';

  @override
  String get previewAutoUpdateSubtitle =>
      'Al guardarla como Permanente: las canciones que agregues a tu playlist principal y coincidan se sumarán a esta playlist.';

  @override
  String smartAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones agregadas a $name',
      one: '1 canción agregada a $name',
    );
    return '$_temp0';
  }

  @override
  String get likedSongs => 'Tus me gusta';

  @override
  String get errorLikedSongsAccess =>
      'PlayTier todavía no puede leer tus \"Tus me gusta\". Cierra sesión y vuelve a entrar desde Ajustes para permitirlo.';

  @override
  String get likedSongsSubtitle => 'Las canciones que guardaste en Spotify';

  @override
  String get shuffleSmart => 'Aleatorio inteligente por niveles';

  @override
  String get shuffleSmartDescription =>
      'Aleatorio inteligente por niveles: ★N suena N veces, con 1 canción parecida a esta lista cada 4';

  @override
  String get smartShuffleFeature => 'El aleatorio inteligente';

  @override
  String get suggestion => 'Sugerencia';

  @override
  String get suggestionNotInMain =>
      'Sugerida por Descubrir: no está en tu playlist principal.';

  @override
  String get notInterested => 'No me interesa';

  @override
  String smartShuffleWait(int seconds) {
    return 'Nuevas sugerencias en $seconds s: esta ronda va sin sugerencias.';
  }

  @override
  String get smartShuffleNone =>
      'No se encontraron sugerencias para esta lista: la ronda va por niveles.';

  @override
  String get smartShuffleFailed =>
      'No se pudieron obtener sugerencias: la ronda va por niveles.';

  @override
  String get widgetNothingPlaying => 'Sin reproducción';

  @override
  String get widgetNotInMain => 'No está en tu principal';

  @override
  String get notificationChannelName => 'Canción y nivel';

  @override
  String get notificationLowerLevel => 'Bajar nivel';

  @override
  String get notificationRaiseLevel => 'Subir nivel';

  @override
  String get notificationOpenApp => 'Abrir PlayTier';

  @override
  String get settingsNotification => 'Notificación';

  @override
  String get settingsLevelNotification => 'Notificación con nivel';

  @override
  String get settingsLevelNotificationSubtitle =>
      'La canción que suena, sus artistas y su nivel, con botones para subirlo o bajarlo. También en la pantalla de bloqueo.';

  @override
  String get levelNotificationDenied =>
      'Android no permitió las notificaciones. Actívalas en los ajustes de la app.';

  @override
  String get shuffleSmartSimple => 'Aleatorio inteligente';

  @override
  String get shuffleSmartSimpleDescription =>
      'Aleatorio inteligente: cada canción 1 vez, con 1 parecida a esta lista cada 4';

  @override
  String get playlistChangeCover => 'Cambiar portada';

  @override
  String get playlistChangeCoverSubtitle =>
      'Una imagen de tu dispositivo, recortada en cuadrado. También cambia en Spotify.';

  @override
  String get playlistCoverNeedsLogin =>
      'Spotify no lo permitió. Cierra sesión y vuelve a entrar para que PlayTier pueda cambiar portadas.';

  @override
  String get playlistCoverFailed =>
      'No se pudo cambiar la portada. Inténtalo de nuevo.';

  @override
  String get appBackground => 'Fondo de la app';

  @override
  String get appBackgroundSubtitle =>
      'Una imagen de tu dispositivo detrás de las pantallas, atenuada para que el texto se lea.';

  @override
  String get appBackgroundRemove => 'Quitar fondo';

  @override
  String get appBackgroundChooseImage => 'Elige una imagen de fondo';

  @override
  String get appBackgroundUpdated => 'Fondo actualizado.';

  @override
  String get appBackgroundFailed => 'No se pudo guardar el fondo.';

  @override
  String get smartShuffleSearching => 'Buscando sugerencias…';

  @override
  String get discoverSearching => 'Buscando… tarda unos segundos.';

  @override
  String get likedChangeCoverSubtitle =>
      'Una imagen de tu dispositivo, recortada en cuadrado. Solo en PlayTier: Liked no es una playlist de Spotify.';

  @override
  String updateAvailable(String version) {
    return 'PlayTier $version está disponible';
  }

  @override
  String updateInstalled(String version) {
    return 'Tienes la $version. Toca para abrir la versión y descargarla.';
  }

  @override
  String get updateCheck => 'Buscar actualizaciones';

  @override
  String get updateCheckSubtitle =>
      'Una vez al día revisa la última versión en GitHub.';
}
