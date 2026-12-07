import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/services/push_service.dart';
import 'package:user_app_flutter/controllers/push_controller.dart';

import 'fixtures.dart';

class RecordingPush extends PushService {
  final calls = <(String, String, bool)>[];
  bool allowed = true;
  Completer<void>? prompt;
  @override
  bool get supported => true;
  @override
  bool get permissionGranted => allowed;
  @override
  Future<bool> sync(String appId, String userId, {bool request = false}) async {
    calls.add((appId, userId, request));
    if (request && prompt != null) await prompt!.future;
    return userId.isNotEmpty && allowed;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('this app uses its own panel App ID, session identity and detaches on logout', () async {
    final push = RecordingPush();
    final app = await FixtureServer().app(push: push);
    await app.storage.set('access_token', 'fixture-token');
    app.config.values['ONESIGNAL_APP_ID'] = '';
    await app.cacheLocale({
      'setting': {
        'push_app_id': '11111111-1111-1111-1111-111111111111',
        'd_push_app_id': '22222222-2222-2222-2222-222222222222',
        's_push_app_id': '33333333-3333-3333-3333-333333333333',
      },
    });
    expect(app.notificationsAvailable, true);
    expect(push.calls.any((call) => call.$3), false);
    await app.setNotifications(true);
    expect(push.calls.last, (
      '11111111-1111-1111-1111-111111111111',
      '7',
      true,
    ));
    push.onOpen?.call();
    push.onOrder?.call();
    expect(app.notificationOpens.value, 1);
    expect(app.orderUpdates.value, 1);
    await app.logout();
    await app.notifications.sync();
    expect(push.calls.last.$2, '');
    push.onOpen?.call();
    expect(app.notificationOpens.value, 1);
    app.dispose();
    expect(push.onOpen, isNull);
  });
  test(
    'logout while OS permission is pending never attaches the previous account',
    () async {
      final push = RecordingPush()..prompt = Completer<void>();
      var identity = '7';
      var enabled = false;
      final controller = PushController(
        service: push,
        appId: () => '11111111-1111-1111-1111-111111111111',
        userId: () => identity,
        readEnabled: () => enabled,
        writeEnabled: (value) async {
          enabled = value;
        },
        onOrder: () {},
        onOpen: () {},
      );
      final pending = controller.setEnabled(true);
      await Future<void>.delayed(Duration.zero);
      identity = '';
      final detached = controller.sync();
      push.prompt!.complete();
      await pending;
      await detached;
      expect(enabled, false);
      expect(push.calls.last.$2, '');
      controller.dispose();
    },
  );
}
