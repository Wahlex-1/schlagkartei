import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/time.dart';
import 'map/base_map.dart';
import 'map/fertiliser_areas.dart';
import 'map/place_names.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppTime.init();
  await loadPlaceNames();
  await loadMapStyle();
  await loadFertiliserAreasSetting();
  runApp(const ProviderScope(child: SchlagkarteiApp()));
}
