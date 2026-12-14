/// Compares release versions like `1.4.0`, `v2.0.0` or `2.0.0+3` (update
/// check, FR-23). Only major.minor.patch counts: a leading `v`, build
/// metadata (`+3`) and pre-release labels (`-beta`) are ignored.
abstract final class VersionCompare {
  /// Whether [candidate] is newer than [installed]. False if either is
  /// not a version.
  static bool isNewer(String candidate, String installed) {
    final a = parse(candidate);
    final b = parse(installed);
    if (a == null || b == null) return false;
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  /// [major, minor, patch], or null if [version] is not a version. Missing
  /// parts are 0 (`2` → 2.0.0).
  static List<int>? parse(String version) {
    var text = version.trim();
    if (text.startsWith('v') || text.startsWith('V')) text = text.substring(1);
    text = text.split('+').first.split('-').first;
    final parts = text.split('.');
    if (parts.isEmpty || parts.length > 3) return null;
    final numbers = <int>[];
    for (final part in parts) {
      final n = int.tryParse(part);
      if (n == null || n < 0) return null;
      numbers.add(n);
    }
    while (numbers.length < 3) {
      numbers.add(0);
    }
    return numbers;
  }

  /// [version] without a leading `v`, for display (`v2.0.0` → `2.0.0`).
  static String display(String version) {
    final text = version.trim();
    return text.startsWith('v') || text.startsWith('V')
        ? text.substring(1)
        : text;
  }
}
