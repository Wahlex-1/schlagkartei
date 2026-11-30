import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/alerts/alert.dart';
import 'package:schlagkartei/overview/overview.dart';
import 'package:schlagkartei/reports/report.dart';
import 'package:schlagkartei/spray/spray_plan.dart';
import 'package:schlagkartei/tasks/task.dart';

final _now = DateTime.utc(2026, 6, 10, 12);
final _today = DateTime.utc(2026, 6, 10);

AlertInfo _alert(
  String id, {
  int? severity,
  Duration age = const Duration(days: 3),
  AlertEventKind? event,
}) => AlertInfo(
  id: id,
  ts: _now.subtract(age),
  category: AlertCategory.damage,
  createdBy: 'u1',
  severity: severity,
  events: [
    if (event != null)
      AlertEventInfo(id: 'e$id', alertId: id, kind: event, ts: _now, createdBy: 'u1'),
  ],
);

TaskInfo _task(String id, {DateTime? due, TaskPriority priority = TaskPriority.normal}) => TaskInfo(
  id: id,
  workTypeId: 'w',
  plotIds: const ['p'],
  active: true,
  version: 1,
  dueDate: due,
  priority: priority,
);

TaskProgressInfo _progress(TaskStatus s) => TaskProgressInfo(
  status: s,
  plots: const {},
  doneBy: const {},
  manualDone: const {},
  workTime: Duration.zero,
);

SprayPlanInfo _plan(String id, DateTime day, SprayPlanStatus status) => SprayPlanInfo(
  id: id,
  plannedDate: day,
  plotIds: const ['p'],
  treatedSharePct: 100,
  waterLPerHa: 400,
  tankVolumeL: 1000,
  status: status,
  items: const [],
  version: 1,
);

void main() {
  test('open alerts: most severe first, seen and new ones counted, reversed ones gone', () {
    final s = alertSummary([
      _alert('a', severity: 2),
      _alert('b', severity: 5, age: const Duration(hours: 2)),
      _alert('c'),
      _alert('d', event: AlertEventKind.seen),
      _alert('e', event: AlertEventKind.resolved, age: const Duration(hours: 1)),
      _alert('f', severity: 5),
      AlertInfo(
        id: 'x',
        ts: _now,
        category: AlertCategory.damage,
        createdBy: 'u1',
        isReversal: true,
        correctsId: 'f',
      ),
    ], _now);
    expect([for (final a in s.open) a.id], ['b', 'a', 'c']);
    expect(s.seen, 1);
    // Resolved ones are not new any more.
    expect(s.newCount, 1);
  });

  test('tasks by urgency; done and cancelled ones are left out', () {
    expect(taskUrgency(_task('t', due: DateTime.utc(2026, 6, 9)), _today), TaskUrgency.overdue);
    expect(taskUrgency(_task('t', due: _today), _today), TaskUrgency.today);
    expect(taskUrgency(_task('t', due: DateTime.utc(2026, 6, 16)), _today), TaskUrgency.thisWeek);
    expect(taskUrgency(_task('t', due: DateTime.utc(2026, 6, 17)), _today), TaskUrgency.later);
    expect(taskUrgency(_task('t'), _today), TaskUrgency.noDate);

    final pending = pendingTasks(
      [
        _task('none'),
        _task('later', due: DateTime.utc(2026, 7, 1)),
        _task('week', due: DateTime.utc(2026, 6, 12)),
        _task('urgent', due: DateTime.utc(2026, 6, 12), priority: TaskPriority.high),
        _task('late', due: DateTime.utc(2026, 6, 1)),
        _task('done', due: DateTime.utc(2026, 6, 1)),
        _task('cancelled'),
      ],
      {'done': _progress(TaskStatus.done), 'cancelled': _progress(TaskStatus.cancelled)},
      _today,
    );
    expect([for (final t in pending) t.id], ['late', 'urgent', 'week', 'later', 'none']);
  });

  test('open spray plans by day', () {
    final plans = openSprayPlans([
      _plan('b', DateTime.utc(2026, 6, 20), SprayPlanStatus.released),
      _plan('done', DateTime.utc(2026, 6, 1), SprayPlanStatus.done),
      _plan('a', DateTime.utc(2026, 6, 12), SprayPlanStatus.draft),
    ]);
    expect([for (final p in plans) p.id], ['a', 'b']);
  });

  test('stock short for the open plans together, or negative', () {
    final s = stockShortages(
      {'enough': 10, 'short': 3, 'negative': -3, 'unused': 5},
      [
        {'enough': 4, 'short': 2},
        {'enough': 5, 'short': 2, 'missing': 2},
      ],
    );
    // The largest gap first.
    expect(
      [for (final x in s) (x.productId, x.available, x.needed)],
      [('negative', -3.0, 0.0), ('missing', 0.0, 2.0), ('short', 3.0, 4.0)],
    );
    expect(s.first.negative, isTrue);
  });

  test('season figures: costs per ha of the plots worked, incomplete costs flagged', () {
    final d = ReportData.fromJson({
      'first_day': '2025-11-01',
      'last_day': '2026-06-10',
      'include_transit': true,
      'labour': [
        {
          'plot_id': 'p1',
          'work_type_id': 'w',
          'field_time_s': 9 * 3600,
          'transit_time_s': 3600,
          'worked_area_m2': 10000,
          'cost': 300,
          'hours_without_rate': 0,
        },
      ],
      'machines': [
        {
          'machine_id': 'm',
          'plot_id': 'p1',
          'work_type_id': 'w',
          'time_s': 3600,
          'cost': 100,
          'hours_without_rate': 0,
        },
      ],
      'material': [
        {'plot_id': 'p2', 'product_id': 'x', 'quantity': 1, 'cost': 0, 'quantity_without_price': 1},
      ],
      'plots': [
        {'id': 'p1', 'name': 'A', 'variety_id': null, 'area_m2': 15000},
        {'id': 'p2', 'name': 'B', 'variety_id': null, 'area_m2': 5000},
        {'id': 'p3', 'name': 'C', 'variety_id': null, 'area_m2': 80000},
      ],
      'varieties': <String, String>{},
      'work_types': <String, Map<String, String>>{},
      'machine_names': <String, String>{},
      'products': <String, Map<String, String>>{},
    });
    final f = seasonFigures(d);
    expect(f.hours, 9);
    expect(f.totalCost, 400);
    // p3 was not worked and does not count.
    expect(f.areaHa, 2);
    expect(f.costPerHa, 200);
    expect(f.transitSharePct, 10);
    expect(f.incomplete, isTrue);
  });
}
