import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/repositories/about_repository.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/track_about.dart';
import '../../shared/widgets/level_stars.dart';
import 'about_view_model.dart';
import 'player_view_model.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/skeleton.dart';

/// Bottom sheet with the artist biography (Wikipedia), genres
/// (MusicBrainz), like level and basic metadata (FR-14). The metadata is
/// always shown, so the sheet is useful even when there is no biography
/// (FR-14.2).
class AboutSheet extends StatelessWidget {
  const AboutSheet({super.key, required this.level});

  /// Like level of the track, or null when it is not in the main playlist.
  final int? level;

  /// Opens the sheet for the track [player] is playing now.
  static Future<void> show(BuildContext context, PlayerViewModel player) {
    final state = player.state;
    if (state == null) return Future.value();
    final repo = context.read<AboutRepository>();
    final level = player.currentLevel;

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: 640,
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (_) => ChangeNotifierProvider(
        create: (_) => AboutViewModel(repo, state)..load(),
        child: AboutSheet(level: level),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AboutViewModel>();
    final about = vm.about;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(track: vm.track),
            const SizedBox(height: 12),
            _Level(level: level),
            if (vm.loading) ...[
              const SizedBox(height: 16),
              const SkeletonParagraph(lines: 5),
            ],
            if (vm.error case final error?) ...[
              const SizedBox(height: 16),
              Text(error, textAlign: TextAlign.center),
              Center(
                child: TextButton.icon(
                  onPressed: vm.load,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.commonRetry),
                ),
              ),
            ],
            if (about != null) _Info(about: about),
            const SizedBox(height: 16),
            _Details(track: vm.track, releaseDate: about?.releaseDate),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.track});

  final PlaybackState track;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(track.trackName, style: text.titleLarge),
        Text(
          track.artistNames.join(', '),
          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Level extends StatelessWidget {
  const _Level({required this.level});

  final int? level;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final value = level;

    if (value == null) {
      return Text(
        context.l10n.notInMainNoLevel,
        style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
      );
    }
    // Read-only here: the level is set in Now Playing.
    return Row(
      children: [
        Text(context.l10n.likeLevel, style: text.titleSmall),
        const SizedBox(width: 8),
        LevelStars(level: value, size: 20),
      ],
    );
  }
}

/// Genres, descriptions and a link with more.
class _Info extends StatelessWidget {
  const _Info({required this.about});

  final TrackAbout about;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final trackText = about.trackDescription;
    final bio = about.artistBio;
    final url = about.moreInfoUrl;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (about.genres.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final genre in about.genres) Chip(label: Text(genre)),
            ],
          ),
        ],
        if (trackText != null)
          _Section(title: l10n.aboutTheTrack, body: trackText),
        if (bio != null)
          _Section(
            title: l10n.aboutTheArtist(
              about.artistName ?? l10n.aboutArtistFallback,
            ),
            body: bio,
          ),
        if (!about.hasDescription) ...[
          const SizedBox(height: 16),
          Text(
            l10n.aboutNoDescription,
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
        if (url != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(url),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(_linkLabel(l10n, url)),
            ),
          ),
      ],
    );
  }
}

/// "Read more on Wikipedia", "More on MusicBrainz"… from the link.
String _linkLabel(AppLocalizations l10n, String url) {
  final host = Uri.tryParse(url)?.host ?? '';
  if (host.endsWith('wikipedia.org')) return l10n.readMoreWikipedia;
  if (host.endsWith('musicbrainz.org')) return l10n.moreOnMusicBrainz;
  return l10n.readMore;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: 4),
          SelectableText(body, style: text.bodyMedium),
        ],
      ),
    );
  }
}

/// Album, release date and duration (FR-14.2).
class _Details extends StatelessWidget {
  const _Details({required this.track, required this.releaseDate});

  final PlaybackState track;
  final String? releaseDate;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final date = releaseDate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n.aboutDetails, style: text.titleMedium),
        const SizedBox(height: 4),
        _Row(label: context.l10n.sortAlbum, value: track.albumName),
        if (date != null) _Row(label: context.l10n.aboutReleased, value: date),
        _Row(label: context.l10n.sortDuration, value: _format(track.duration)),
      ],
    );
  }

  static String _format(Duration d) {
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    if (d.inHours == 0) return '${d.inMinutes}:$seconds';
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    return '${d.inHours}:$minutes:$seconds';
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          Expanded(child: Text(value, style: text.bodyMedium)),
        ],
      ),
    );
  }
}
