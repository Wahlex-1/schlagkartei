import 'package:http/http.dart' as http;

/// No own cache on the web (ADR-013); the browser caches tiles itself.
http.Client? tileHttpClient() => null;

/// The web has no own tile cache.
Future<bool> tileCached(Uri url) async => false;
