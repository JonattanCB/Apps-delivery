import 'package:flutter_test/flutter_test.dart';
import 'package:store/services/api_service.dart';
import 'package:store/services/push_service.dart';

import 'fixtures.dart';

class FakePush extends PushService {
  @override
  bool get supported => true;
  final identities = <String>[];
  bool permission = true;
  int prompts = 0;
  @override
  bool get permissionGranted => permission;
  @override
  Future<bool> sync(
    String appId,
    String storeId, {
    bool request = false,
  }) async {
    identities.add(storeId);
    if (request) prompts++;
    return storeId.isNotEmpty && permission;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('notifications request permission only on explicit opt-in and detach after logout', () async {
    final push = FakePush();
    final f = await Fixture.create(push: push);
    await f.app.syncNotifications();
    expect(push.prompts, 0);
    expect(push.identities.every((id) => id.isEmpty), true);
    await f.app.setNotifications(true);
    expect(f.app.notificationsEnabled, true);
    expect(push.identities.last, '7');
    expect(push.prompts, 1);
    push.onOrder?.call();
    push.onOpen?.call();
    expect(f.app.orderUpdates.value, 1);
    expect(f.app.notificationOpens.value, 1);
    await f.app.logout();
    await f.app.syncNotifications();
    expect(push.identities.last, '');
    expect(f.app.session.authenticated, false);
    f.app.dispose();
    expect(push.onOrder, isNull);
  });
  test('denied notifications never appear enabled', () async {
    final push = FakePush()..permission = false;
    final f = await Fixture.create(push: push);
    await expectLater(
      f.app.setNotifications(true),
      throwsA(isA<ApiException>()),
    );
    expect(f.app.notificationsEnabled, false);
    expect(f.app.session.authenticated, true);
    f.app.dispose();
  });
  test('permission changes from settings are reflected and missing config never fakes activation', () async {
    final push = FakePush();
    final f = await Fixture.create(push: push);
    await f.app.setNotifications(true);
    expect(f.app.notificationsPermitted, true);
    push.permission = false;
    f.app.refreshNotificationPermission();
    expect(f.app.notificationsPermitted, false);
    f.app.config.values.remove('ONESIGNAL_APP_ID');
    expect(f.app.notificationsAvailable, false);
    await f.app.setNotifications(false);
    expect(f.app.notificationsEnabled, false);
    await expectLater(
      f.app.setNotifications(true),
      throwsA(isA<ApiException>()),
    );
    expect(f.app.notificationsEnabled, false);
    f.app.dispose();
  });
}
