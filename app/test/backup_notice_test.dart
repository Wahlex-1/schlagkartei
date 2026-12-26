import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/session.dart';
import 'package:schlagkartei/ui/overview/backup_notice.dart';

import 'support/overview_farm.dart';

void main() {
  test('only a failing backup that is set up gives a notice', () {
    expect(backupTroubleFromJson({'configured': false}), isNull);
    expect(
      backupTroubleFromJson({'configured': true, 'last_success': '2026-12-03T01:31:00Z'}),
      isNull,
    );
    final trouble = backupTroubleFromJson({
      'configured': true,
      'last_success': '2026-12-01T01:31:00Z',
      'failing_since': '2026-12-02T02:06:00Z',
    })!;
    expect(trouble.since, DateTime.utc(2026, 12, 2, 2, 6));
    expect(trouble.lastSuccess, DateTime.utc(2026, 12, 1, 1, 31));
  });

  OverviewFarm farm({required bool phone, Role role = Role.admin}) => OverviewFarm(
    phone: phone,
    role: role,
    backup: BackupTrouble(
      since: DateTime.utc(2026, 12, 2, 2, 6),
      lastSuccess: DateTime.utc(2026, 12, 1, 1, 31),
    ),
  );

  testWidgets('the web app names the day the trouble began', (tester) async {
    await tester.pumpWidget(farm(phone: false).app());
    await tester.pumpAndSettle();
    expect(find.text('Datensicherung schlägt fehl seit 2.12.2026'), findsOneWidget);
    expect(find.text('Letzte erfolgreiche Sicherung: 1.12.2026'), findsOneWidget);
    expect(find.text('Gerade ist nichts fällig'), findsNothing);
  });

  testWidgets('the phones and other people do not show it', (tester) async {
    for (final f in [farm(phone: true), farm(phone: false, role: Role.staff)]) {
      await tester.pumpWidget(f.app());
      await tester.pumpAndSettle();
      expect(find.text('Gerade ist nichts fällig'), findsOneWidget);
      expect(find.textContaining('Datensicherung'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
