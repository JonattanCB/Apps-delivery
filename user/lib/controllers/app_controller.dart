import 'package:flutter/foundation.dart';

import 'dart:async';

import '../services/push_service.dart';
import 'push_controller.dart';

import '../config/app_config.dart';
import '../models/json.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import 'account_controller.dart';
import 'auth_controller.dart';
import 'cart_controller.dart';
import 'catalog_controller.dart';
import 'checkout_controller.dart';
import 'content_controller.dart';
import 'location_controller.dart';
import 'orders_controller.dart';

class AppController extends ChangeNotifier {
  AppController(this.config, this.storage, this.api, {this.push}) {
    notifications.addListener(_pushChanged);
    api.onSessionCleared = () async {
      await notifications.sync();
      _pushChanged();
    };
  }
  final PushService? push;
  bool _disposed = false;
  final orderUpdates = ValueNotifier<int>(0),
      notificationOpens = ValueNotifier<int>(0);
  late final notifications = PushController(
    service: push,
    appId: () => string(config.values['ONESIGNAL_APP_ID']).trim().isNotEmpty
        ? string(config.values['ONESIGNAL_APP_ID']).trim()
        : string(settings['push_app_id']).trim(),
    userId: () => storage.authenticated && storage.has('access_token')
        ? storage.get('user_id')
        : '',
    readEnabled: () => storage.get('push_enabled') == '1',
    writeEnabled: (value) => storage.set('push_enabled', value ? '1' : '0'),
    onOrder: () => orderUpdates.value++,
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
  final AppStorage storage;
  final Api api;
  late final AuthController auth = AuthController(api, signIn);
  late final CatalogController catalog = CatalogController(
    api,
    storage,
    cacheLocale,
  );
  late final CartController cart = CartController(api, storage, syncCart);
  late final AccountController account = AccountController(api, storage);
  late final OrdersController orders = OrdersController(api, cacheOrders);
  late final CheckoutController checkout = CheckoutController(api, storage);
  late final ContentController content = ContentController(api, storage);
  late final LocationController location = LocationController(
    api,
    config,
    storage,
  );
  Json get text => object(storage.json('app_text'));
  Json get settings => object(storage.json('setting'));
  Json get user => object(storage.json('user_data'));
  int get cartCount => number(storage.get('cart_count')).toInt();
  String label(String key, String fallback) => string(text[key], fallback);
  String get currency => string(settings['currency'], 'S/ ');
  bool get activeCart => storage.has('cart_store_id') || cartCount > 0;
  bool storeConflict(dynamic id) =>
      storage.has('cart_store_id') &&
      storage.get('cart_store_id') != string(id);

  Future<void> initialize() async {
    await storage.initialize();
    // Older installations saved a user ID without the server session token.
    // Treat that incomplete state as a guest instead of making private calls.
    if (storage.authenticated && !storage.has('access_token')) {
      await storage.removeAll(['user_id', 'user_data']);
    }
    if (storage.get('lid') != '0') {
      await storage.removeAll(['app_text', 'lang_data']);
    }
    await storage.set('lid', '0');
    await notifications.sync();
    final lat = number(storage.get('current_lat'));
    final lng = number(storage.get('current_lng'));
    // Drop stale locations from the previous country before onboarding.
    if (storage.hasLocation && !inPeruViewport(lat, lng)) {
      await clearLocation();
    }
  }

  Future<void> clearLocation() => storage.removeAll([
    'current_lat',
    'current_lng',
    'current_add',
    'current_postal_code',
    'city_id',
    'jalate_user_onboarding_done',
    'jalate_skip_auto_location_once',
  ]);
  Future<void> loadLocale() async {
    final response = await api.getLang(0);
    await cacheLocale(response);
    // The original routes language selection directly to city and enforces Spanish.
    if (!storage.has('lang_data')) {
      await storage.setJson(
        'lang_data',
        rows(response['data']).firstOrNull ?? {'id': 0, 'type': 0},
      );
    }
  }

  Future<void> cacheLocale(Json response) async {
    if (response['text'] is Map) {
      await storage.setJson('app_text', response['text']);
    }
    if (response['setting'] is Map) {
      await storage.setJson('setting', response['setting']);
    }
    if (response['country'] is List) {
      await storage.setJson('country', response['country']);
    }
    await notifications.sync();
    notifyListeners();
  }

  Future<void> signIn(Json user) async {
    await storage.set('user_id', user['id']);
    await storage.setJson('user_data', user);
    await notifications.sync();
    notifyListeners();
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
    await storage.clearPersonalData();
    await notifications.sync();
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      if (storage.authenticated) await api.logout();
    } catch (_) {
      /* The original also clears a disconnected session. */
    }
    await storage.removeAll([
      'user_id',
      'user_data',
      'access_token',
      'token_type',
      'expires_at',
    ]);
    await notifications.sync();
    notifyListeners();
  }

  Future<void> syncCart(dynamic payload, {Json? fallbackStore}) async {
    final cart = object(payload);
    final items = payload is List ? rows(payload) : rows(cart['data']);
    final count = items.fold<int>(
      0,
      (sum, item) => sum + number(item['qty'] ?? 1).toInt(),
    );
    if (count > 0) {
      await storage.set('cart_count', count);
      final meta = object(cart['store_meta'] ?? fallbackStore);
      final id = meta['id'] ?? items.first['store_id'];
      if (present(id)) {
        await storage.set('cart_store_id', id);
        await storage.set('store_id', id);
        if (meta.isNotEmpty) await storage.setJson('cart_store_meta', meta);
      }
    } else {
      await clearCart();
    }
    notifyListeners();
  }

  Future<void> clearCart() async {
    await storage.removeAll([
      'cart_store_id',
      'store_id',
      'cart_store_meta',
      'cart_count',
      'checkout_data',
      'checkout_pending_address_refresh',
      'checkout_payment_draft',
      'cooking_notes',
    ]);
    notifyListeners();
  }

  Future<void> cacheOrders(List<Json> orders) async {
    await storage.set('running_order_count', orders.length);
    if (orders.isEmpty) {
      await storage.removeAll(['running_order_id', 'running_order_store_id']);
    } else {
      final order = orders.first;
      await storage.set('running_order_id', order['id'] ?? order['order_id']);
      await storage.set(
        'running_order_store_id',
        order['store_id'] ??
            order['sid'] ??
            order['storeId'] ??
            object(order['store'])['id'],
      );
    }
    notifyListeners();
  }

  Future<void> saveLocation(
    double lat,
    double lng,
    String address, {
    String? postal,
    bool nearest = false,
  }) async {
    await storage.set('current_lat', lat);
    await storage.set('current_lng', lng);
    await storage.set('current_add', address);
    if (postal != null) await storage.set('current_postal_code', postal);
    syncCity(lat, lng, nearest: nearest);
    notifyListeners();
  }

  void syncCity(double lat, double lng, {bool nearest = false}) {
    final cities = rows(storage.json('city_cache'));
    cities.sort(
      (a, b) => distanceKm(
        number(a['lat']),
        number(a['lng']),
        lat,
        lng,
      ).compareTo(distanceKm(number(b['lat']), number(b['lng']), lat, lng)),
    );
    final city = cities
        .where(
          (c) =>
              present(c['lat']) &&
              present(c['lng']) &&
              (nearest ||
                  distanceKm(number(c['lat']), number(c['lng']), lat, lng) <=
                      number(c['max_km'])),
        )
        .firstOrNull;
    if (city != null) {
      storage.set('city_id', city['id']);
    } else {
      storage.remove('city_id');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    api.onSessionCleared = null;
    notifications.removeListener(_pushChanged);
    notifications.dispose();
    orderUpdates.dispose();
    notificationOpens.dispose();
    super.dispose();
  }
}
