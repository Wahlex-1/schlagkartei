/// Build settings passed with `--dart-define` (docs/BETRIEB.md, ADR-037).
abstract final class AppConfig {
  /// The farm server, e.g. `https://schlagkartei.example.de`, for a build of one
  /// farm only: mobile apps then only accept enrollment codes of this server.
  /// Empty in the shared build for every farm, which asks before it connects
  /// (ADR-056). The web app always talks to the server it was loaded from (ADR-013).
  static const serverUrl = String.fromEnvironment('SERVER_URL');

  static Uri? get server => serverUrl.isEmpty ? null : Uri.parse(serverUrl);

  /// Build number of an Android app from the website (`--dart-define=APP_BUILD=…`,
  /// set by the release script). 0 in every other build, which then never looks for
  /// a newer version (ADR-074).
  static const appBuild = int.fromEnvironment('APP_BUILD');

  /// Where the website names the newest Android app.
  static const updateInfoUrl = String.fromEnvironment(
    'UPDATE_INFO_URL',
    defaultValue: 'https://open-schlagkartei.de/download/android/version.json',
  );
}
