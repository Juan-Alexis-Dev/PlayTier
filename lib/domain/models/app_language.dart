/// Language of the app chosen in Settings (FR-20.1).
enum AppLanguage {
  /// The device's language when it is Spanish or English; else English.
  system,
  spanish,
  english;

  /// Language code for the app's locale; null follows the device.
  String? get code => switch (this) {
    system => null,
    spanish => 'es',
    english => 'en',
  };
}
