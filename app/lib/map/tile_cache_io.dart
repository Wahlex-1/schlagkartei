import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../data/database_files.dart';

/// HTTP client for map tiles with a file cache: tiles already on disk are served from
/// there (also offline), new ones are stored after loading. The cache lives in the app
/// data directory and is wiped together with it (docs/SPEC.md §6).
class TileCacheClient extends http.BaseClient {
  TileCacheClient._();

  static final instance = TileCacheClient._();

  // Limited parallelism and timeouts: on a weak connection hundreds of hanging tile
  // requests would otherwise block the I/O threads of the app.
  final _network = IOClient(
    HttpClient()
      ..maxConnectionsPerHost = 6
      ..connectionTimeout = const Duration(seconds: 10)
      ..idleTimeout = const Duration(seconds: 60)
      ..connectionFactory = _connect,
  );

  // Resolve each host once and only IPv4: some home routers answer the AAAA query
  // only after seconds, which slowed down every tile connection (seen in the Bonitur app).
  static final _addresses = <String, Future<InternetAddress>>{};

  static Future<ConnectionTask<Socket>> _connect(Uri uri, String? proxyHost, int? proxyPort) async {
    final address = await (_addresses[uri.host] ??=
        InternetAddress.lookup(
          uri.host,
          type: InternetAddressType.IPv4,
        ).then((l) => l.first).catchError((Object e) {
          _addresses.remove(uri.host);
          throw e;
        }));
    // The looked-up address keeps the host name, so TLS checks the certificate against it.
    return uri.scheme == 'https'
        ? SecureSocket.startConnect(address, uri.port)
        : Socket.startConnect(address, uri.port);
  }

  static const _timeout = Duration(seconds: 25);

  /// File for a tile URL; WMS tiles carry their tile coordinate in the parameter `tile`.
  Future<File> fileFor(Uri url) async {
    final base = '${(await appDataDirectory()).path}/tiles';
    final tile = url.queryParameters['tile'];
    if (tile != null) return File('$base/${url.host}/$tile.jpg');
    return File('$base/${url.host}${url.path}');
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.method != 'GET') return _network.send(request);
    final file = await fileFor(request.url);
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      return http.StreamedResponse(
        Stream.value(bytes),
        200,
        contentLength: bytes.length,
        request: request,
      );
    }
    final response = await http.Response.fromStream(await _network.send(request).timeout(_timeout))
        .timeout(_timeout);
    if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(response.bodyBytes);
    }
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      contentLength: response.bodyBytes.length,
      request: request,
      headers: response.headers,
    );
  }
}

http.Client? tileHttpClient() => TileCacheClient.instance;

/// Whether the tile of [url] is already on the device.
Future<bool> tileCached(Uri url) async => (await TileCacheClient.instance.fileFor(url)).exists();
