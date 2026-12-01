import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:schlagkartei/map/base_map.dart';
import 'package:schlagkartei/map/tile_prefetch.dart';

void main() {
  test('tile numbers as in web mercator', () {
    expect((tileX(0, 1), tileY(0, 1)), (1, 1));
    expect((tileX(-180, 3), tileY(85, 3)), (0, 0));
    // A point in the Palatinate at level 15.
    expect((tileX(8.1, 15), tileY(49.3, 15)), (17121, 11211));
  });

  test('a plot with its margin, every tile once, also where plots overlap', () {
    const sw = LatLng(49.3, 8.1);
    const ne = LatLng(49.301, 8.1015);
    final box = (sw, ne);
    final grown = grow(box, 50);
    expect(grown.$1.latitude, closeTo(49.3 - 50 / 111320, 1e-9));
    expect(grown.$2.longitude, greaterThan(ne.longitude));

    final one = tilesCovering([box], 10, 18);
    final twice = tilesCovering([box, box], 10, 18);
    expect(twice, one);
    // Coarse levels hold the plot in a single tile, fine ones need several.
    expect(one.where((t) => t.$1 == 10), hasLength(1));
    expect(one.where((t) => t.$1 == 18).length, greaterThan(1));
  });

  test('the URLs are those the map loads, so the cache serves them', () {
    final urls = prefetchUrls([(const LatLng(49.3, 8.1), const LatLng(49.301, 8.1015))]);
    final aerial = urls.where((u) => u.$1.host == 'geo4.service24.rlp.de').toList();
    expect(aerial.map((u) => u.$1.queryParameters['tile']), contains(startsWith('20/')));
    expect(aerial.first.$1, aerialTileUrl(10, tileX(8.1 - 0.001, 10), tileY(49.3, 10)));
    expect(urls.map((u) => u.$1.path), contains(contains('hillshade')));
    expect(urls.map((u) => u.$1).toSet(), hasLength(urls.length));
  });

  test('loading counts failures and can be stopped', () async {
    var calls = 0;
    final client = MockClient((r) async {
      calls++;
      return http.Response(r.url.path.endsWith('bad') ? '' : 'x', 200);
    });
    final prefetch = TilePrefetch(client, parallel: 2);
    await prefetch.run([
      Uri.parse('https://t/a'),
      Uri.parse('https://t/bad'),
      Uri.parse('https://t/c'),
    ]);
    expect(prefetch.progress.value.done, 2);
    expect(prefetch.progress.value.failed, 1);
    expect(prefetch.progress.value.finished, isTrue);

    calls = 0;
    final run = prefetch.run([for (var i = 0; i < 100; i++) Uri.parse('https://t/$i')]);
    prefetch.cancel();
    await run;
    expect(calls, lessThan(100));
    expect(prefetch.progress.value.running, isFalse);
  });
}
