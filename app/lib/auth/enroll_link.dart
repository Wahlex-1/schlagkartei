/// Content of the enrollment QR code (docs/SPEC.md §6):
/// `schlagkartei://enroll?server=<URL>&token=<Token>`
class EnrollLink {
  const EnrollLink({required this.server, required this.token});

  final Uri server;
  final String token;

  /// Plain http is only accepted with [allowHttp] (debug builds against a local server).
  static EnrollLink? tryParse(String? raw, {bool allowHttp = false}) {
    if (raw == null) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'schlagkartei' || uri.host != 'enroll') {
      return null;
    }
    final server = Uri.tryParse(uri.queryParameters['server'] ?? '');
    final token = uri.queryParameters['token'] ?? '';
    if (server == null ||
        !(server.scheme == 'https' || (allowHttp && server.scheme == 'http')) ||
        server.host.isEmpty ||
        token.length < 16) {
      return null;
    }
    return EnrollLink(server: server, token: token);
  }

  /// The server as people know it: host, with the port only when it is unusual.
  String get serverLabel => server.hasPort ? '${server.host}:${server.port}' : server.host;

  /// Whether the code belongs to [expected]; any server when none is set.
  bool isFor(Uri? expected) => expected == null || server.origin == expected.origin;
}
