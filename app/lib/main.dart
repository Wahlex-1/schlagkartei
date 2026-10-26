import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/time.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppTime.init();
  runApp(const ProviderScope(child: SchlagkarteiApp()));
}
