import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/time.dart';
import 'map/place_names.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppTime.init();
  await loadPlaceNames();
  runApp(const ProviderScope(child: SchlagkarteiApp()));
}
