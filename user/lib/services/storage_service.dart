import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/json.dart';

class AppStorage {
  AppStorage(this.preferences, {FlutterSecureStorage? secureStorage})
    : secureStorage = secureStorage ?? const FlutterSecureStorage(),
      _token = preferences.getString('access_token') ?? '';
  final FlutterSecureStorage secureStorage;
  String _token;
  static const tokenKey = 'customer_access_token';

  Future<void> initialize() async {
    // Keychain can outlive an iOS uninstall. Never adopt a token without the
    // matching local account metadata after reinstalling the app.
    if (!has('user_id')) {
      await remove('access_token');
      return;
    }
    final saved = await secureStorage.read(key: tokenKey);
    final legacy = preferences.getString('access_token') ?? '';
    _token = saved ?? legacy;
    if (_token.isNotEmpty && saved == null) {
      await secureStorage.write(key: tokenKey, value: _token);
    }
    // Remove the readable legacy copy only after a successful secure write.
    await preferences.remove('access_token');
  }

  Future<void> clearPersonalData() async {
    await remove('access_token');
    await preferences.clear();
  }

  final SharedPreferences preferences;
  String get(String key, [String fallback = '']) => key == 'access_token'
      ? (_token.isEmpty ? fallback : _token)
      : string(preferences.getString(key), fallback);
  bool has(String key) => get(key).isNotEmpty;
  dynamic json(String key, [dynamic fallback]) {
    try {
      return jsonDecode(get(key));
    } catch (_) {
      return fallback;
    }
  }

  Future<void> set(String key, dynamic value) async {
    if (key == 'access_token') {
      if (value == null || value.toString().isEmpty) {
        await remove(key);
      } else {
        await secureStorage.write(key: tokenKey, value: value.toString());
        _token = value.toString();
        await preferences.remove(key);
      }
      return;
    }
    if (value == null) {
      await remove(key);
    } else {
      await preferences.setString(key, value.toString());
    }
  }

  Future<void> setJson(String key, dynamic value) => set(
    key,
    jsonEncode(
      (key == 'user_data' || key == 'setting') && value is Map
          ? Map.fromEntries(
              value.entries.where(
                (e) => !RegExp(
                  r'password|secret|access_token|reset_token|vcode|private_key|stripe_skey|push_rest_api',
                  caseSensitive: false,
                ).hasMatch(e.key.toString()),
              ),
            )
          : value,
    ),
  );
  Future<void> remove(String key) async {
    if (key == 'access_token') {
      await secureStorage.delete(key: tokenKey);
      _token = '';
    }
    await preferences.remove(key);
  }

  Future<void> removeAll(Iterable<String> keys) async {
    for (final key in keys) {
      await remove(key);
    }
  }

  String identifier(String key, {bool device = false}) {
    if (has(key)) return get(key);
    final random = Random.secure();
    final value = device
        ? 'app-${DateTime.now().millisecondsSinceEpoch}-${random.nextInt(2000000000).toRadixString(36)}'
        : '${random.nextInt(2000000000) + 1}';
    preferences.setString(key, value);
    return value;
  }

  String get cartNo => identifier('cart_no');
  String get tempUserId => identifier('temp_user_id');
  String get deviceId => identifier('jalate_device_id', device: true);
  bool get authenticated => has('user_id');
  bool get hasLocation =>
      has('current_lat') &&
      has('current_lng') &&
      double.tryParse(get('current_lat')) != null &&
      double.tryParse(get('current_lng')) != null;
  String get postalCode {
    final saved = get('current_postal_code');
    if (RegExp(r'^\d{5}$').hasMatch(saved)) return saved;
    return RegExp(r'\b\d{5}\b').firstMatch(get('current_add'))?.group(0) ?? '';
  }
}
