import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/auth_controller.dart';
import 'package:schlagkartei/l10n/gen/app_localizations.dart';
import 'package:schlagkartei/ui/tasks/task_track_map.dart';
import 'package:schlagkartei/ui/theme.dart';
import 'package:schlagkartei/ui/work/task_track_layers.dart';
import 'package:schlagkartei/work/task_tracks.dart';
import 'package:schlagkartei/work/work_master.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => Directory.systemTemp.path,
    );
  });

  Future<void> pump(WidgetTester tester, List<TaskTrackLine> lines) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(null),
          taskTracksProvider.overrideWith((ref, id) => Stream.value(lines)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: TaskTrackMap(taskId: 't', plots: [], taskPlotIds: []),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 1));
  }

  TaskTrackLine line(String key, {required bool live}) => TaskTrackLine(
    key: key,
    userId: 'u-$key',
    name: key == 'a' ? 'Max' : 'Ion',
    machineKind: MachineKind.tractor,
    live: live,
    startedAt: DateTime.utc(2026, 6),
    points: const [(49.15, 8.05), (49.151, 8.05)],
  );

  testWidgets('without lines it says how they come about', (tester) async {
    await pump(tester, const []);
    expect(find.textContaining('Noch keine Fahrlinien'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('names who is working now', (tester) async {
    await pump(tester, [line('a', live: true), line('b', live: false)]);
    expect(find.text('Gerade unterwegs: Max'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('counts the lines when nobody is working', (tester) async {
    await pump(tester, [line('b', live: false)]);
    expect(find.text('1 Fahrlinie'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
