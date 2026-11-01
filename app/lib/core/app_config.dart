/// Build settings passed with `--dart-define` (docs/BETRIEB.md, ADR-037).
abstract final class AppConfig {
  /// The farm server, e.g. `https://schlagkartei.example.de`; empty in builds
  /// without it. Mobile apps then only accept enrollment codes of this server;
  /// the web app always talks to the server it was loaded from (ADR-013).
  static const serverUrl = String.fromEnvironment('SERVER_URL');

  static Uri? get server => serverUrl.isEmpty ? null : Uri.parse(serverUrl);
}
