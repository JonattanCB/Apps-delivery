import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/json.dart';

abstract class TokenVault {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class SecureTokenVault implements TokenVault {
  final FlutterSecureStorage storage = const FlutterSecureStorage();
  @override
  Future<String?> read() => storage.read(key: 'store_access_token');
  @override
  Future<void> write(String value) =>
      storage.write(key: 'store_access_token', value: value);
  @override
  Future<void> delete() => storage.delete(key: 'store_access_token');
}

class SessionStore extends ChangeNotifier {
  SessionStore(this.preferences, this.vault);
  final SharedPreferences preferences;
  final TokenVault vault;
  String? token;
  Json get user => object(json('user_data'));
  String get id => string(user['id']);
  String get(String key) => string(preferences.getString(key));
  dynamic json(String key) {
    try {
      return jsonDecode(get(key));
    } catch (_) {
      return null;
    }
  }

  bool get authenticated => present(token) && present(id);
  Future<void> initialize() async {
    token = await vault.read();
    final expiry = DateTime.tryParse(get('expires_at'));
    if (!present(token) ||
        (expiry != null && expiry.isBefore(DateTime.now()))) {
      await clear();
    }
  }

  Future<void> set(String key, dynamic value) =>
      preferences.setString(key, string(value));
  Future<void> setJson(String key, dynamic value) =>
      set(key, jsonEncode(value));
  Future<void> saveSession(Json response) async {
    final value = string(response['access_token']);
    if (value.isEmpty || !present(object(response['user'])['id'])) {
      throw StateError('El servidor no entregó una sesión válida.');
    }
    await vault.write(value);
    token = value;
    await setJson('user_data', publicProfile(object(response['user'])));
    await set('expires_at', response['expires_at']);
    notifyListeners();
  }

  static Json publicProfile(Json user) => Map.fromEntries(
    user.entries.where(
      (e) => !RegExp(
        r'password|secret|token|stripe_skey|razor_secret|reset_',
        caseSensitive: false,
      ).hasMatch(e.key),
    ),
  );
  Future<void> saveUser(Json user) async {
    await setJson('user_data', publicProfile(user));
    notifyListeners();
  }

  Future<void> clear() async {
    await vault.delete();
    token = null;
    for (final key in ['user_data', 'expires_at', 'summary', 'cached_orders']) {
      await preferences.remove(key);
    }
    notifyListeners();
  }

  Json get location => {
    if (present(get('current_lat')) && present(get('current_lng'))) ...{
      'lat': get('current_lat'),
      'lng': get('current_lng'),
    },
  };
}
