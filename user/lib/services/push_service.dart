import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:flutter/foundation.dart';

/// Native notifications; only initialized after the user opts in.
class PushService {
  bool initialized = false;
  bool disposed = false;
  String activeAppId = '';
  bool get supported =>
      !kIsWeb &&
      [
        TargetPlatform.android,
        TargetPlatform.iOS,
      ].contains(defaultTargetPlatform);
  String identity = '';
  void Function()? onOrder;
  void Function()? onOpen;
  void Function()? onPermission;
  bool Function(String)? isCurrentIdentity;
  void permissionChanged(bool granted) => onPermission?.call();

  void foreground(OSNotificationWillDisplayEvent event) => onOrder?.call();
  void opened(OSNotificationClickEvent event) => onOpen?.call();

  Future<bool> sync(String appId, String userId, {bool request = false}) async {
    if (disposed || !supported) return false;
    if (initialized && userId.isNotEmpty && activeAppId != appId) {
      throw StateError('La configuración de avisos cambió. Reinicia la app.');
    }
    if (!initialized) {
      if (userId.isEmpty) return false;
      await OneSignal.initialize(appId);
      await OneSignal.Location.setShared(false);
      if (disposed) return false;
      initialized = true;
      activeAppId = appId;
      OneSignal.Notifications.addPermissionObserver(permissionChanged);
      OneSignal.Notifications.addForegroundWillDisplayListener(foreground);
      OneSignal.Notifications.addClickListener(opened);
    }
    if (userId.isEmpty) {
      await OneSignal.User.pushSubscription.optOut();
      await OneSignal.User.removeTag('user_id');
      await OneSignal.logout();
      identity = '';
      return false;
    }
    if (request) {
      // Permission dialogs can outlive the authenticated session. Clear the old
      // targeting tag before prompting; opt in only after rechecking identity.
      await OneSignal.User.pushSubscription.optOut();
      await OneSignal.User.removeTag('user_id');
      identity = '';
      if (!await OneSignal.Notifications.requestPermission(true)) return false;
    }
    if (disposed ||
        (isCurrentIdentity != null && !isCurrentIdentity!(userId))) {
      return false;
    }
    if (!request && !OneSignal.Notifications.permission) {
      await OneSignal.User.pushSubscription.optOut();
      identity = '';
      return false;
    }
    if (identity != userId || request) {
      // A stable alias lets the server erase all subscriptions for a deleted account.
      await OneSignal.login(userId);
      if (disposed ||
          (isCurrentIdentity != null && !isCurrentIdentity!(userId))) {
        await OneSignal.logout();
        return false;
      }
      await OneSignal.User.addTagWithKey('user_id', userId);
      await OneSignal.User.pushSubscription.optIn();
      identity = userId;
    }
    return true;
  }

  bool get permissionGranted =>
      initialized && OneSignal.Notifications.permission;

  void dispose() {
    disposed = true;
    if (initialized) {
      OneSignal.Notifications.removePermissionObserver(permissionChanged);
      OneSignal.Notifications.removeForegroundWillDisplayListener(foreground);
      OneSignal.Notifications.removeClickListener(opened);
    }
    onOrder = null;
    onOpen = null;
    onPermission = null;
    isCurrentIdentity = null;
  }
}
