import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/core/time.dart';
import 'package:schlagkartei/ui/work/work_session_screen.dart';
import 'package:schlagkartei/work/work_session.dart';

/// Work started without a task, the task created afterwards (ADR-106).
void main() {
  setUpAll(AppTime.init);

  test('the new task takes type, plots, people and day of the work', () {
    // 21:30 UTC is 23:30 in Berlin: still 4 May.
    final work = const WorkBookings(userId: 'anna').create(
      crewUserIds: ['anna', 'bogdan'],
      workTypeId: 'pruning',
      source: 'gps',
      segments: [
        WorkSegment(
          plotId: 'p1',
          plotAreaM2: 5000,
          startedAt: DateTime.utc(2026, 5, 4, 21, 30),
          endedAt: DateTime.utc(2026, 5, 4, 22, 30),
        ),
        WorkSegment(
          plotId: 'p2',
          plotAreaM2: 5000,
          startedAt: DateTime.utc(2026, 5, 4, 22, 30),
          endedAt: DateTime.utc(2026, 5, 4, 23, 30),
        ),
      ],
    );
    final prefill = taskPrefillFor(work);
    expect(prefill.workTypeId, 'pruning');
    expect(prefill.plotIds, ['p1', 'p2']);
    expect(prefill.assignedIds, ['anna', 'bogdan']);
    expect(prefill.due, DateTime.utc(2026, 5, 4));
    expect(prefill.workSessionId, work.id);
  });
}
