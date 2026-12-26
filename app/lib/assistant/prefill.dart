import 'package:flutter/material.dart';

import '../alerts/alert.dart';
import '../tasks/task.dart';
import 'assistant.dart';

/// What a suggestion of the assistant fills into a normal form (ADR-095).
/// The person checks and saves there; the usual checks apply.

class WorkPrefill {
  const WorkPrefill({
    this.workTypeId,
    this.plotIds = const [],
    this.day,
    this.start,
    this.hours,
    this.machineId,
    this.crewIds = const [],
    this.note,
  });

  factory WorkPrefill.fromProposal(Proposal p) => WorkPrefill(
    workTypeId: p.ref('work_type')?.id,
    plotIds: [for (final r in p.refs('plots')) r.id],
    day: _date(p.text('date')),
    start: _time(p.text('start_time')),
    hours: (p.data['hours'] as num?)?.toDouble(),
    machineId: p.ref('machine')?.id,
    crewIds: [for (final r in p.refs('people')) r.id],
    note: p.text('note'),
  );

  final String? workTypeId;
  final List<String> plotIds;

  /// The day as UTC midnight, like the form keeps it.
  final DateTime? day;
  final TimeOfDay? start;
  final double? hours;
  final String? machineId;
  final List<String> crewIds;
  final String? note;
}

class TaskPrefill {
  const TaskPrefill({
    this.workTypeId,
    this.plotIds = const [],
    this.title,
    this.due,
    this.priority,
    this.assignedIds = const [],
    this.notes,
    this.workSessionId,
    this.done = false,
    this.workTypeKey,
  });

  factory TaskPrefill.fromProposal(Proposal p) => TaskPrefill(
    workTypeId: p.ref('work_type')?.id,
    plotIds: [for (final r in p.refs('plots')) r.id],
    title: p.text('title'),
    due: _date(p.text('due_date')),
    priority: TaskPriority.values.where((v) => v.name == p.text('priority')).firstOrNull,
    assignedIds: [for (final r in p.refs('assigned')) r.id],
    notes: p.text('notes'),
  );

  final String? workTypeId;
  final List<String> plotIds;
  final String? title;
  final DateTime? due;
  final TaskPriority? priority;
  final List<String> assignedIds;
  final String? notes;

  /// A work entry started without a task: booked to the new task once it is
  /// saved (ADR-106).
  final String? workSessionId;

  /// Opens the form with "already done" switched on (ADR-112).
  final bool done;

  /// Fixed name of the work type, where its id is not at hand.
  final String? workTypeKey;
}

class AlertPrefill {
  const AlertPrefill({this.category, this.plotId, this.severity, this.description});

  factory AlertPrefill.fromProposal(Proposal p) => AlertPrefill(
    category: AlertCategory.values.where((v) => v.name == p.text('category')).firstOrNull,
    plotId: p.ref('plot')?.id,
    severity: p.data['severity'] as int?,
    description: p.text('description'),
  );

  final AlertCategory? category;
  final String? plotId;
  final int? severity;
  final String? description;
}

DateTime? _date(String? value) {
  final d = value == null ? null : DateTime.tryParse(value);
  return d == null ? null : DateTime.utc(d.year, d.month, d.day);
}

TimeOfDay? _time(String? value) {
  final parts = value?.split(':');
  if (parts == null || parts.length < 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h > 23 || m > 59) return null;
  return TimeOfDay(hour: h, minute: m);
}
