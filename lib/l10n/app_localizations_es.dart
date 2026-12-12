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
}
