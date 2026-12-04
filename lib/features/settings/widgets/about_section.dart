import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_info.dart';
import '../../../shared/widgets/app_logo.dart';

/// Settings → About: app version, open-source licenses and the data
/// sources PlayTier uses (attributions).
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  static const _sources = [
    (
      name: 'Spotify',
      use: 'Your playlists, track data and playback',
      url: 'https://www.spotify.com',
    ),
    (
      name: 'MusicBrainz',
      use: 'Genres, artist search and links',
      url: 'https://musicbrainz.org',
    ),
    (
      name: 'ListenBrainz',
      use: 'Discover: popular and similar music',
      url: 'https://listenbrainz.org',
    ),
    (
      name: 'Wikipedia',
      use: 'Artist biographies (CC BY-SA)',
      url: 'https://www.wikipedia.org',
    ),
    (
      name: 'LRCLIB',
      use: 'Synced lyrics',
      url: 'https://lrclib.net',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AboutListTile(
          icon: Icon(Icons.info_outline),
          applicationName: AppInfo.name,
          applicationIcon: AppLogo(size: 48),
          applicationVersion: AppInfo.version,
          applicationLegalese: '${AppInfo.license}\n'
              'Not affiliated with or endorsed by Spotify.',
          child: Text('About ${AppInfo.name} ${AppInfo.version}'),
        ),
        ListTile(
          leading: const Icon(Icons.code),
          title: const Text('Source code'),
          subtitle: const Text('github.com/Juan-Alexis-Dev/PlayTier'),
          onTap: () => _open(AppInfo.repositoryUrl),
        ),
        for (final source in _sources)
          ListTile(
            leading: const Icon(Icons.public),
            title: Text('Data from ${source.name}'),
            subtitle: Text(source.use),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _open(source.url),
          ),
      ],
    );
  }

  static Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}