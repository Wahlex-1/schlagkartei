import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'app_config.dart';

/// A newer Android app on the website than the one running (ADR-074).
class AppUpdate {
  const AppUpdate({required this.version, required this.build, required this.page});

  final String version;
  final int build;

  /// The download page, opened in the browser; installing stays with the user.
  final Uri page;
}

/// The update named in the website's `version.json`, if newer than [current];
/// null for anything unreadable.
AppUpdate? newerUpdate(String body, int current) {
  try {
    final j = jsonDecode(body);
    if (j is! Map<String, dynamic>) return null;
    final build = j['build'];
    final version = j['version'];
    final page = Uri.tryParse(j['page'] as String? ?? '');
    if (build is! int || version is! String || page == null || page.scheme != 'https') {
      return null;
    }
    return build > current ? AppUpdate(version: version, build: build, page: page) : null;
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

/// Asks the website once per start, in the background; offline or on any error
/// there is simply no notice. Only Android apps from the website ask.
Future<AppUpdate?> checkForUpdate({
  required int current,
  required bool android,
  http.Client? client,
}) async {
  if (current <= 0 || !android) return null;
  final c = client ?? http.Client();
  try {
    final response = await c
        .get(Uri.parse(AppConfig.updateInfoUrl))
        .timeout(const Duration(seconds: 10));
    return response.statusCode == 200 ? newerUpdate(response.body, current) : null;
  } on Object {
    return null;
  } finally {
    if (client == null) c.close();
  }
}

final appUpdateProvider = FutureProvider<AppUpdate?>(
  (ref) => checkForUpdate(
    current: AppConfig.appBuild,
    android: !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
  ),
);

/// Build number the user put off with "Later"; asks again at the next start.
final dismissedUpdateProvider = NotifierProvider<DismissedUpdate, int?>(DismissedUpdate.new);

class DismissedUpdate extends Notifier<int?> {
  @override
  int? build() => null;

  void dismiss(int build) => state = build;
}
