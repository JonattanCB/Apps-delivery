import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/json.dart';
import '../models/alert_message.dart';
import '../services/api_service.dart';
import '../services/session_store.dart';
import '../services/push_service.dart';
import 'push_controller.dart';

class AppController extends ChangeNotifier {
  AppController(this.config, this.session, this.api, {this.push}) {
    session.addListener(sessionChanged);
    notifications.addListener(changed);
  }
  final AppConfig config;
  final SessionStore session;
  final StoreApi api;
  final PushService? push;
  final orderUpdates = ValueNotifier<int>(0);
  final notificationOpens = ValueNotifier<int>(0);
  late final notifications = PushController(
    service: push,
    appId: () => pushAppId,
    userId: () => session.authenticated ? session.id : '',
    readEnabled: () => session.get('push_enabled') == '1',
    writeEnabled: (value) => session.set('push_enabled', value ? '1' : '0'),
    onOrder: () => orderUpdates.value++,
    onOpen: () => notificationOpens.value++,
  );
  bool get notificationsEnabled => notifications.enabled;
  bool get notificationsPermitted => notifications.permitted;
  bool get notificationsAvailable => notifications.available;
  String get pushAppId =>
      string(config.values['ONESIGNAL_APP_ID']).trim().isNotEmpty
      ? string(config.values['ONESIGNAL_APP_ID']).trim()
      : string(settings['s_push_app_id']).trim();
  void sessionChanged() {
    changed();
    syncNotifications();
  }

  Future<void> syncNotifications() => notifications.sync();
  Future<void> setNotifications(bool enabled) =>
      notifications.setEnabled(enabled);
  Future<void> refreshNotifications() async {
    await loadLocale();
    changed();
  }

  void refreshNotificationPermission() => changed();

  bool foreground = true, disposed = false;
  Json get user => session.user;
  Json get settings => object(session.json('settings'));
  bool get open => number(user['open']) == 0;
  String get currency =>
      string(settings['currency'], config.get('DEFAULT_CURRENCY', 'S/ '));
  void changed() {
    if (!disposed) notifyListeners();
  }

  Future<void> cache(Json data) async {
    if (data['setting'] is Map) {
      await session.setJson('settings', {
        for (final entry in object(data['setting']).entries)
          if (const {
            'currency',
            'email',
            'phone',
            'whatsapp',
            's_push_app_id',
          }.contains(entry.key))
            entry.key: entry.value,
      });
    }
    if (data['store'] is Map) {
      await session.saveUser({...user, ...object(data['store'])});
    }
    if (data['text'] is Map) await session.setJson('texts', data['text']);
    changed();
  }

  Future<void> loadLocale() async {
    await cache(await api.locale());
    await syncNotifications();
  }

  Future<void> login(String identity, String password) async {
    final data = await api.post('login', {
      'email': identity.trim(),
      'password': password,
    });
    if (data['msg'] != 'done') {
      throw ApiException(
        alertMessageEs(
          data['msg'],
          fallback: 'Los datos de acceso no son correctos.',
        ),
      );
    }
    if (!present(data['access_token'])) {
      throw const ApiException(
        'Tu tienda está pendiente de activación. Contacta a soporte.',
      );
    }
    await session.saveSession(data);
  }

  Future<Json> requestAccountDeletion(String password) async {
    final result = await api.post('account-deletion', {
      'password': password,
      'confirm': true,
    });
    if (result['success'] != true ||
        !['pending', 'completed'].contains(result['status']) ||
        !present(result['reference'])) {
      throw const ApiException(
        'No se confirmó la solicitud. Intenta nuevamente.',
      );
    }
    await clearDeletedAccount();
    return result;
  }

  Future<void> clearDeletedAccount() async {
    await session.clear();
    await session.preferences.clear();
    await notifications.sync();
  }

  Future<void> logout() => session.clear();
  Future<void> setOpen(bool value) async =>
      cache(await api.availability(value));
  @override
  void dispose() {
    disposed = true;
    session.removeListener(sessionChanged);
    notifications.removeListener(changed);
    notifications.dispose();
    orderUpdates.dispose();
    notificationOpens.dispose();
    api.close();
    super.dispose();
  }
}
