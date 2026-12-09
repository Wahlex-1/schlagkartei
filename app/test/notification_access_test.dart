import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/work/notification_access.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(notificationChannel, null));

  test('asks the native side and passes on its answer', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(notificationChannel, (call) async {
      calls.add(call.method);
      return true;
    });
    expect(await requestNotificationAccess(), isTrue);
    expect(calls, ['request']);
  });

  test('a refusal or a missing native side never stops the work', () async {
    messenger.setMockMethodCallHandler(notificationChannel, (_) async => false);
    expect(await requestNotificationAccess(), isFalse);

    messenger.setMockMethodCallHandler(
      notificationChannel,
      (_) async => throw PlatformException(code: 'x'),
    );
    expect(await requestNotificationAccess(), isFalse);

    messenger.setMockMethodCallHandler(notificationChannel, null);
    expect(await requestNotificationAccess(), isFalse);
  });
}
