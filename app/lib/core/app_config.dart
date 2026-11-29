/// Build settings passed with `--dart-define` (docs/BETRIEB.md, ADR-037).
abstract final class AppConfig {
  /// The farm server, e.g. `https://schlagkartei.example.de`, for a build of one
  /// farm only: mobile apps then only accept enrollment codes of this server.
  /// Empty in the shared build for every farm, which asks before it connects
  /// (ADR-056). The web app always talks to the server it was loaded from (ADR-013).
  static const serverUrl = String.fromEnvironment('SERVER_URL');

  static Uri? get server => serverUrl.isEmpty ? null : Uri.parse(serverUrl);
}
