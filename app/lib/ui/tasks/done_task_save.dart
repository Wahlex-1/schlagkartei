import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../auth/auth_controller.dart';
import '../../fertilising/fertilising.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../spray/spray_application.dart';
import '../../tasks/done_task.dart';
import '../fertilising/fert_texts.dart';
import '../messages.dart' show showSnack;
import '../spray/application_texts.dart';
import '../stock/stock_section.dart';
import '../work/work_session_texts.dart';
import 'task_texts.dart';

/// Stores the finished task with its records in one request (ADR-112). Returns the
/// id of the task; null when it was not stored, with the reason shown and the form
/// left as it is.
Future<String?> saveDoneTask(
  BuildContext context,
  WidgetRef ref,
  DoneTaskDraft draft, {
  required List<PlotInfo> plots,
  ApplicationRecord? application,
  List<FertiliserRecordInfo> records = const [],
}) async {
  final l10n = AppLocalizations.of(context);
  final services = ref.read(servicesProvider);
  if (services == null) return null;
  final work = draft.work(
    plots,
    userId: services.session.user.id,
    hasRecord: application != null || records.isNotEmpty,
  );
  if (work != null && draft.time is DoneSpan && !await confirmNotBookedTwice(context, ref, work)) {
    return null;
  }
  final request = draft.sender.prepare(
    draft.request(
      plotIds: [for (final p in plots) p.id],
      work: work,
      application: application,
      records: records,
    ),
  );
  final String id;
  try {
    id = (await services.taskAdmin.createDone(request)).id;
  } on Object catch (e) {
    if (context.mounted) showSnack(context, doneTaskErrorText(l10n, e));
    return null;
  }
  // Stored; what goes wrong from here on comes with the next refresh.
  try {
    await refreshTasks(services);
  } on Object catch (_) {}
  if (context.mounted) {
    ref
      ..invalidate(workSessionsProvider)
      ..invalidate(sprayApplicationsProvider);
    refreshFertilising(ref);
    refreshStock(ref);
    showSnack(context, l10n.taskDoneSaved);
  }
  return id;
}

String doneTaskErrorText(AppLocalizations l10n, Object error) => switch (error) {
  NetworkException() => l10n.taskDoneOffline,
  ApiException(code: 'done_task_differs') => l10n.taskDoneConflict,
  ApiException(code: 'in_future') => l10n.taskDoneFuture,
  ApiException(code: 'application_required' || 'record_required') => l10n.taskDoneRecordRequired,
  _ => taskSaveErrorText(l10n, error),
};
