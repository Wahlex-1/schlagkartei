import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/work/live_work.dart';
import 'package:schlagkartei/work/work_session.dart';

DateTime _at(int hour, [int minute = 0, int second = 0]) =>
    DateTime.utc(2026, 5, 4, hour, minute, second);

void main() {
  final start = LiveWork.start(
    crewUserIds: ['me'],
    workTypeId: 'pruning',
    now: _at(8),
    plotId: 'p1',
  );

  test('people who come later count from then, those who leave up to then', () {
    final work = start.changeCrew(['me', 'anna'], 2, _at(9)).changeCrew(['anna'], 2, _at(11));
    expect(work.crewChanges, [_at(9), _at(11)]);
    expect(work.crewAt(_at(8, 30)), 0);
    expect(work.crewAt(_at(9)), 1);
    expect(work.crewAt(_at(12)), 2);
    expect(
      [for (var i = 0; i < 3; i++) (work.crew(i).$1.join(','), work.crew(i).$2)],
      [('me', 0), ('me,anna', 2), ('anna', 2)],
    );

    // Kept across restarts.
    final again = LiveWork.fromJson(jsonDecode(jsonEncode(work.toJson())) as Map<String, dynamic>);
    expect(again.crewChanges, work.crewChanges);
    expect(again.crew(1).$1, work.crew(1).$1);
    expect(again.crew(1).$2, 2);
  });

  test('a change within a minute only corrects the crew', () {
    expect(start.changeCrew(['me', 'anna'], 0, _at(8, 0, 30)).crewBefore, isEmpty);
    final changed = start.changeCrew(['me', 'anna'], 0, _at(9));
    final undone = changed.changeCrew(['me'], 0, _at(9, 0, 20));
    expect(undone.crewBefore, isEmpty);
    expect(undone.crewUserIds, ['me']);
    expect(changed.changeCrew(['me', 'anna'], 0, _at(10)), same(changed));
  });

  test('a time span is cut where the crew changed', () {
    expect(cutAt(_at(8), _at(10), [_at(9), _at(11)]), [(_at(8), _at(9)), (_at(9), _at(10))]);
    expect(cutAt(_at(8), _at(9), [_at(9)]), [(_at(8), _at(9))]);
  });

  test('saving makes one entry per crew, each over its own time', () {
    final work = start.changeCrew(['me', 'anna'], 1, _at(9));
    WorkSegment seg(int from, int to) =>
        WorkSegment(plotId: 'p1', plotAreaM2: 4000, startedAt: _at(from), endedAt: _at(to));
    final entries = liveEntries(
      work,
      [seg(8, 9), seg(9, 11)],
      bookings: const WorkBookings(userId: 'me'),
      source: 'live',
      endedAt: _at(11),
    );
    expect(
      [for (final e in entries) (e.crewUserIds.join(','), e.helpers)],
      [('me', 0), ('me,anna', 1)],
    );
    expect(
      [for (final e in entries) (e.startedAt, e.endedAt)],
      [(_at(8), _at(9)), (_at(9), _at(11))],
    );
    expect(entries.last.records, hasLength(2));
  });
}
