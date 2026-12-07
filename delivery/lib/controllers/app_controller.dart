import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/json.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/session_store.dart';
import '../services/push_service.dart';
import 'push_controller.dart';

class AppController extends ChangeNotifier {
  AppController(
    this.config,
    this.session,
    this.api, {
    LocationService? location,
    this.push,
  }) : location = location ?? LocationService() {
    session.addListener(_sessionChanged);
    notifications.addListener(_pushChanged);
    unawaited(notifications.sync());
  }
  final PushService? push;
  final orderUpdates = ValueNotifier<int>(0),
      notificationOpens = ValueNotifier<int>(0);
  late final notifications = PushController(
    service: push,
    appId: () => string(config.values['ONESIGNAL_APP_ID']).trim().isNotEmpty
        ? string(config.values['ONESIGNAL_APP_ID']).trim()
        : string(settings['d_push_app_id']).trim(),
    userId: () => session.authenticated ? session.id : '',
    readEnabled: () => session.get('push_enabled') == '1',
    writeEnabled: (value) => session.set('push_enabled', value ? '1' : '0'),
    onOrder: () {
      if (foreground) orderUpdates.value++;
    },
    onOpen: () => notificationOpens.value++,
  );
  void _pushChanged() {
    if (!_disposed) notifyListeners();
  }

  bool get notificationsAvailable => notifications.available;
  bool get notificationsEnabled => notifications.enabled;
  bool get notificationsPermitted => notifications.permitted;
  Future<void> setNotifications(bool value) => notifications.setEnabled(value);
  Future<void> refreshNotifications() => loadLocale();
  final AppConfig config;
  final SessionStore session;
  final DeliveryApi api;
  final LocationService location;
  final Map<String, Json> previews = {};
  final Map<String, Json> assignedOrders = {};
  Timer? _locationTimer;
  Future<void>? _availabilityReady;
  bool _available = false;
  bool _disposed = false;
  bool foreground = true, _updatingLocation = false;
  String? locationError;
  Json get user => session.user;
  Json get settings => object(session.json('settings'));
  Json get summary => object(session.json('summary'));
  String get currency =>
      string(summary['currency'], config.get('DEFAULT_CURRENCY', 'S/ '));
  bool get online => session.authenticated && _available;
  bool get creditUsable => summary.isEmpty
      ? truth(user['credito_buena_fe_usable']) &&
            number(user['credito_buena_fe']) > 0
      : truth(summary['credit_usable']) &&
            number(summary['current_credit']) > 0;
  void _sessionChanged() {
    unawaited(notifications.sync());
    if (!session.authenticated) {
      _locationTimer?.cancel();
      _available = false;
      _availabilityReady = null;
      previews.clear();
      assignedOrders.clear();
    }
    notifyListeners();
  }

  Future<void> cache(Json response) async {
    if (response['setting'] is Map) {
      await session.setJson('settings', response['setting']);
    }
    if (response['text'] is Map) {
      await session.setJson('texts', response['text']);
    }
    if (response['summary'] is Map) {
      await session.setJson('summary', response['summary']);
    }
    if (response['dboy'] is Map) {
      await cacheUser(object(response['dboy']));
    }
    notifyListeners();
  }

  Future<void> loadLocale() async {
    await cache(await api.locale());
    await notifications.sync();
  }

  Future<void> login(String identity, String password) async {
    final response = await api.post('login', {
      'email': identity.trim(),
      'password': password,
    });
    _available = false;
    _availabilityReady = null;
    _locationTimer?.cancel();
    await session.saveSession({
      ...response,
      'user': {...object(response['user']), 'online': 0},
    });
    try {
      await prepareAvailability();
    } catch (_) {
      await session.clear();
      rethrow;
    }
  }

  Future<void> cacheUser(Json value) async {
    // Profile/home responses may have started before the last status change.
    // Availability only changes after a successful explicit setStatus request.
    await session.saveUser({...user, ...value, 'online': _available ? 1 : 0});
  }

  void rememberOrder(Json value) {
    final id = string(value['id']);
    if (id.isEmpty) return;
    assignedOrders[id] = Map<String, dynamic>.from(value);
    previews.remove(id);
  }

  void forgetOrder(String id) {
    assignedOrders.remove(id);
    previews.remove(id);
  }

  Future<void> prepareAvailability() async {
    if (!session.authenticated) return;
    final pending = _availabilityReady;
    if (pending != null) return pending;
    _available = false;
    _locationTimer?.cancel();
    final operation = () async {
      await api.status(false);
      await session.saveUser({...user, 'online': 0});
    }();
    _availabilityReady = operation;
    try {
      await operation;
    } catch (_) {
      _availabilityReady = null;
      rethrow;
    }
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

  Future<void> logout() async {
    if (online) await api.status(false);
    _locationTimer?.cancel();
    await session.clear();
  }

  Future<void> setOnline(bool value) async {
    await prepareAvailability();
    if (value) await syncLocation(requestPermission: true, required: true);
    await api.status(value);
    _available = value;
    await session.saveUser({...user, 'online': value ? 1 : 0});
    if (value) {
      startLocationSync();
    } else {
      _locationTimer?.cancel();
    }
  }

  Future<void> syncLocation({
    bool requestPermission = false,
    bool required = false,
  }) async {
    if (_updatingLocation || !session.authenticated || !foreground) return;
    _updatingLocation = true;
    try {
      final point = await location.current(
        requestPermission: requestPermission,
      );
      await session.set('current_lat', point.latitude);
      await session.set('current_lng', point.longitude);
      await api.updateLocation();
      locationError = null;
    } catch (e) {
      locationError = e.toString();
      if (required) rethrow;
    } finally {
      _updatingLocation = false;
      if (!_disposed) notifyListeners();
    }
  }

  void startLocationSync() {
    _locationTimer?.cancel();
    if (!session.authenticated || !online || !foreground) return;
    unawaited(syncLocation());
    _locationTimer = Timer.periodic(
      Duration(
        seconds: config.integer('LOCATION_INTERVAL_SECONDS', 15).clamp(10, 300),
      ),
      (_) => syncLocation(),
    );
  }

  void setForeground(bool active) {
    foreground = active;
    if (active) _pushChanged();
    if (active) {
      startLocationSync();
    } else {
      _locationTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _locationTimer?.cancel();
    session.removeListener(_sessionChanged);
    notifications.removeListener(_pushChanged);
    notifications.dispose();
    orderUpdates.dispose();
    notificationOpens.dispose();
    api.close();
    super.dispose();
  }
}
