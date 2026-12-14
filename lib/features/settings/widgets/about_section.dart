import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_info.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_logo.dart';
import 'update_section.dart';

/// Settings → About: app version, new-version notice (FR-23),
/// open-source licenses and the data sources PlayTier uses
/// (attributions).
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  /// Data sources and what PlayTier uses each one for (attributions).
  static List<({String name, String use, String url})> _sources(
    AppLocalizations l10n,
  ) => [
    (
      name: 'Spotify',
      use: l10n.aboutUseSpotify,
      url: 'https://www.spotify.com',
    ),
    (
      name: 'MusicBrainz',
      use: l10n.aboutUseMusicBrainz,
      url: 'https://musicbrainz.org',
    ),
    (
      name: 'ListenBrainz',
      use: l10n.aboutUseListenBrainz,
      url: 'https://listenbrainz.org',
    ),
    (
      name: 'Wikipedia',
      use: l10n.aboutUseWikipedia,
      url: 'https://www.wikipedia.org',
    ),
    (name: 'LRCLIB', use: l10n.aboutUseLrcLib, url: 'https://lrclib.net'),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AboutListTile(
          icon: const Icon(Icons.info_outline),
          applicationName: AppInfo.name,
          applicationIcon: const AppLogo(size: 48),
          applicationVersion: AppInfo.version,
          applicationLegalese: '${AppInfo.license}\n${l10n.aboutNotAffiliated}',
          child: Text(l10n.aboutApp(AppInfo.name, AppInfo.version)),
        ),
        const UpdateSection(),
        ListTile(
          leading: const Icon(Icons.code),
          title: Text(l10n.aboutSourceCode),
          subtitle: const Text('github.com/Juan-Alexis-Dev/PlayTier'),
          onTap: () => _open(AppInfo.repositoryUrl),
        ),
        for (final source in _sources(l10n))
          ListTile(
            leading: const Icon(Icons.public),
            title: Text(l10n.aboutDataFrom(source.name)),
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
