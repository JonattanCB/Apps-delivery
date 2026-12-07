import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:delivery_flutter_new/services/push_service.dart';

class NativeTestPush extends PushService {
  @override
  bool get supported => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('native permission reply registers exact server tag even before observer cache updates', () async {
    final calls = <MethodCall>[];
    for (final name in [
      'OneSignal',
      'OneSignal#location',
      'OneSignal#notifications',
      'OneSignal#user',
      'OneSignal#pushsubscription',
      'OneSignal#inappmessages',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (call) async {
            calls.add(call);
            if (call.method == 'OneSignal#permission') return false;
            if (call.method == 'OneSignal#requestPermission') return true;
            if (call.method == 'OneSignal#pushSubscriptionOptedIn') {
              return false;
            }
            return null;
          });
    }
    final service = NativeTestPush()..isCurrentIdentity = (id) => id == '7';
    expect(
      await service.sync(
        '11111111-1111-1111-1111-111111111111',
        '7',
        request: true,
      ),
      true,
    );
    expect(OneSignal.Notifications.permission, false);
    expect(
      calls.any(
        (c) =>
            c.method == 'OneSignal#addTags' &&
            (c.arguments as Map)['user_id'] == '7',
      ),
      true,
    );
    expect(calls.where((c) => c.method == 'OneSignal#optIn'), hasLength(1));
    // Revoking and restoring OS permission must restore the subscription too.
    OneSignal.Notifications.onNotificationPermissionDidChange(false);
    expect(
      await service.sync('11111111-1111-1111-1111-111111111111', '7'),
      false,
    );
    expect(service.identity, isEmpty);
    OneSignal.Notifications.onNotificationPermissionDidChange(true);
    expect(
      await service.sync('11111111-1111-1111-1111-111111111111', '7'),
      true,
    );
    expect(calls.where((c) => c.method == 'OneSignal#optIn'), hasLength(2));
    await service.sync('11111111-1111-1111-1111-111111111111', '');
    expect(
      calls.any(
        (c) => c.method == 'OneSignal#setShared' && c.arguments == false,
      ),
      true,
    );
    expect(
      calls.any(
        (c) =>
            c.method == 'OneSignal#removeTags' &&
            (c.arguments as List).contains('user_id'),
      ),
      true,
    );
    expect(calls.last.method, 'OneSignal#logout');
    service.dispose();
  });
}
