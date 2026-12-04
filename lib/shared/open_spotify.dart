import 'package:url_launcher/url_launcher.dart';

/// Opens the Spotify app (`spotify:` link); if no app handles it, opens
/// the web player. Returns false when neither could be opened.
Future<bool> openSpotify() async {
  for (final url in [Uri.parse('spotify:'), Uri.https('open.spotify.com')]) {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } on Exception {
      // No handler for this link (PlatformException): try the next one.
    }
  }
  return false;
}
