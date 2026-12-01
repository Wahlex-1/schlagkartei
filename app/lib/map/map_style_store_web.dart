import 'package:web/web.dart' as web;

const _key = 'schlagkartei.map_style';

/// The stored name of the last chosen map background, or null.
Future<String?> readMapStyle() async => web.window.localStorage.getItem(_key);

Future<void> writeMapStyle(String name) async => web.window.localStorage.setItem(_key, name);
