import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_exception.dart';
import '../../auth/app_services.dart';
import '../../auth/auth_controller.dart';
import '../../core/time.dart';
import '../../fertilising/fertilising.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../plots/plot.dart';
import '../../spray/spray_application.dart';
import '../../tasks/done_task.dart';
import '../../tasks/task.dart';
import '../../work/work_session.dart';
import '../fertilising/fert_texts.dart';
import '../messages.dart' show showSnack;
import '../spray/application_texts.dart';
import '../stock/stock_section.dart';
import '../work/work_session_texts.dart';
import 'task_texts.dart';

/// Stores the finished task with its records at once: `admin` in one request (ADR-112),
/// staff on the device, also offline (ADR-126). Returns the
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
  if (!services.session.isAdmin) {
    try {
      await _saveOnDevice(ref, services, draft, plots, work, application, records);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, taskErrorText(l10n, e));
      return null;
    }
    if (context.mounted) _showStored(context, ref);
    return draft.taskId;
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
  if (context.mounted) _showStored(context, ref);
  return id;
}

/// A fresh read, so the task does not look unfinished or without its record.
void _showStored(BuildContext context, WidgetRef ref) {
  ref
    ..invalidate(workSessionsProvider)
    ..invalidate(sprayApplicationsProvider);
  refreshFertilising(ref);
  refreshStock(ref);
  showSnack(context, AppLocalizations.of(context).taskDoneSaved);
}

/// All or nothing. The outbox keeps the order, so the server knows the task before what
/// belongs to it.
Future<void> _saveOnDevice(
  WidgetRef ref,
  AppServices services,
  DoneTaskDraft draft,
  List<PlotInfo> plots,
  WorkSessionInfo? work,
  ApplicationRecord? application,
  List<FertiliserRecordInfo> records,
) {
  final me = services.session.user.id;
  final task = TaskInfo(
    id: draft.taskId,
    title: draft.title,
    workTypeId: draft.workTypeId,
    plotIds: [for (final p in plots) p.id],
    dueDate: draft.day,
    assignedUserIds: draft.crewIds,
    notes: draft.notes,
    materials: draft.materials,
    treatment: draft.treatment,
    active: true,
    version: 1,
  );
  // Work on whole plots finishes them by itself; a record alone needs the ticks, which
  // also those see who do not get the records (ADR-114).
  final now = AppTime.nowUtc();
  final at = AppTime.onDay(draft.day);
  final ticks = [
    if (work == null)
      for (final id in task.plotIds)
        TaskBookings(userId: me)
            .event(task.id, TaskEventKind.plotDone, ts: at.isAfter(now) ? now : at, plotId: id),
  ];
  return services.db!.transaction(() async {
    await services.tasks.create(task, userId: me);
    if (application != null) await services.sprayApplications.record(application);
    if (records.isNotEmpty) await services.fertilising.save(records);
    if (work != null) await services.workSessions.record(work);
    for (final t in ticks) {
      await services.tasks.recordEvent(t);
    }
  });
}

String doneTaskErrorText(AppLocalizations l10n, Object error) => switch (error) {
  NetworkException() => l10n.taskDoneOffline,
  ApiException(code: 'done_task_differs') => l10n.taskDoneConflict,
  ApiException(code: 'in_future') => l10n.taskDoneFuture,
  ApiException(code: 'application_required' || 'record_required') => l10n.taskDoneRecordRequired,
  _ => taskSaveErrorText(l10n, error),
};
