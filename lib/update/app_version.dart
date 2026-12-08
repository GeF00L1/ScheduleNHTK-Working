/// Модель версии приложения и правила сравнения версий (SemVer + build number).
library;

class AppVersion implements Comparable<AppVersion> {
  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.buildNumber,
  });

  final int major;
  final int minor;
  final int patch;
  final int? buildNumber;

  /// Шаблон для строк вида `1.3.0+4`, `v1.3.0`, `app-release-v1.3.0+4-2026-12-08.apk`.
  static final RegExp _versionPattern = RegExp(
    r'(?:^|[^0-9])v?(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?',
    caseSensitive: false,
  );

  /// Разбирает версию из тега релиза, имени APK-файла или строки версии.
  static AppVersion? tryParse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final match = _versionPattern.firstMatch(trimmed);
    if (match == null) return null;
    final major = int.tryParse(match.group(1) ?? '');
    final minor = int.tryParse(match.group(2) ?? '');
    final patch = int.tryParse(match.group(3) ?? '');
    if (major == null || minor == null || patch == null) return null;
    final build =
        match.group(4) != null ? int.tryParse(match.group(4)!) : null;
    return AppVersion(
      major: major,
      minor: minor,
      patch: patch,
      buildNumber: build,
    );
  }

  /// Например: `1.3.0`
  String get semver => '$major.$minor.$patch';

  /// Например: `1.3.0+4` или `1.3.0`
  String get fullLabel =>
      buildNumber != null ? '$semver+$buildNumber' : semver;

  /// Например: `1.3.0 (сборка 4)` или `1.3.0`
  String get humanLabel =>
      buildNumber != null ? '$semver (сборка $buildNumber)' : semver;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    if (buildNumber != null && other.buildNumber != null) {
      return buildNumber!.compareTo(other.buildNumber!);
    }
    return 0;
  }

  /// Возвращает `true`, если данная версия строго новее [current].
  bool isNewerThan(AppVersion current) => compareTo(current) > 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppVersion &&
          major == other.major &&
          minor == other.minor &&
          patch == other.patch &&
          buildNumber == other.buildNumber;

  @override
  int get hashCode => Object.hash(major, minor, patch, buildNumber);

  @override
  String toString() => fullLabel;
}
