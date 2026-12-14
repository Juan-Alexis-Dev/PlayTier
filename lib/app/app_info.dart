/// App name, version and links for Settings → About.
///
/// Keep [version] in step with `pubspec.yaml` when tagging a release.
abstract final class AppInfo {
  static const name = 'PlayTier';
  static const version = '2.0.0';
  static const repository = 'Juan-Alexis-Dev/PlayTier';
  static const repositoryUrl = 'https://github.com/$repository';
  static const license = 'MIT License';

  /// Android package, for the Spotify Dashboard (Android packages).
  static const androidPackage = 'com.juanalexisdev.playtier';

  /// SHA-1 of the key that signs the published APKs
  /// (`android/key.properties`). Every user adds it next to
  /// [androidPackage] in their own Spotify app, so App Remote accepts the
  /// published APK. Get it with:
  /// `keytool -list -v -keystore <release.jks> -alias playtier`.
  static const androidReleaseSha1 =
      '6A:2B:3B:2E:D1:5F:A2:13:B1:F6:A0:65:79:98:25:D6:AA:44:44:16';
}
