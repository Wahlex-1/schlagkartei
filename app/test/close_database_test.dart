import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/auth/app_services.dart';
import 'package:schlagkartei/data/database.dart';

void main() {
  test('a paused query stream does not keep the database open (ADR-103)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final sub = db.select(db.outbox).watch().listen((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    // As Riverpod does for screens out of sight.
    sub.pause();

    await AppServices.closeDatabase(db).timeout(const Duration(seconds: 5));

    await expectLater(db.select(db.outbox).get(), throwsA(anything));
  });
}
