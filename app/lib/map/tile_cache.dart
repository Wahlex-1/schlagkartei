// Mobile keeps map tiles on disk for use without network; the web relies on the browser cache.
export 'tile_cache_web.dart' if (dart.library.io) 'tile_cache_io.dart';
