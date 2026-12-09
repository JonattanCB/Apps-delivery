import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/json.dart';
import '../models/alert_message.dart';
import 'storage_service.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => alertMessageEs(message);
}

/// The existing server contract, including its original endpoint spelling.
class Api {
  Api(this.config, this.storage, {http.Client? client})
    : client = client ?? http.Client();
  final AppConfig config;
  final AppStorage storage;
  final http.Client client;
  Future<void> Function()? onSessionCleared;
  String read(String key) => storage.get(key, 'null');
  Json get language => {'lid': read('lid')};
  Json get location => {'lat': read('current_lat'), 'lng': read('current_lng')};
  Uri uri(String path, [Json query = const {}]) => Uri.parse(config.apiUrl)
      .resolve(path)
      .replace(
        queryParameters: query.isEmpty
            ? null
            : query.map(
                (key, value) => MapEntry(key, value?.toString() ?? 'null'),
              ),
      );
  Map<String, String> get sessionHeaders => {
    'Accept': 'application/json',
    if (storage.has('access_token'))
      'Authorization': 'Bearer ${storage.get('access_token')}',
    if (storage.has('access_token'))
      'X-Dtodo-Token': storage.get('access_token'),
  };

  Future<Json> get(String path, [Json query = const {}]) =>
      _request('GET', path, query, null);
  Future<Json> post(String path, Json payload, [Json query = const {}]) =>
      _request('POST', path, query, payload);
  Future<Json> _request(
    String method,
    String path,
    Json query,
    Json? payload,
  ) async {
    try {
      final response = method == 'GET'
          ? await client
                .get(uri(path, query), headers: sessionHeaders)
                .timeout(const Duration(seconds: 25))
          : await client
                .post(
                  uri(path, query),
                  headers: {
                    ...sessionHeaders,
                    'Content-Type': 'application/json',
                  },
                  body: jsonEncode(payload),
                )
                .timeout(const Duration(seconds: 25));
      return await decode(response);
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado en responder. Intenta nuevamente.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No pudimos conectar con el servidor. Revisa tu conexión.',
      );
    }
  }

  Future<Json> decode(http.Response response) async {
    if (response.statusCode == 401) {
      await storage.removeAll([
        'user_id',
        'user_data',
        'access_token',
        'token_type',
        'expires_at',
      ]);
      await onSessionCleared?.call();
    }
    Json data;
    try {
      data = object(jsonDecode(utf8.decode(response.bodyBytes)));
    } catch (_) {
      throw const ApiException('El servidor devolvió una respuesta no válida.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(alertMessageEs(data));
    }
    return data;
  }

  Future<Json> welcome() => get('welcome', {'lang_id': 0});
  Future<Json> getStore(dynamic id) => get('getStore', {
    'lang_id': read('lid'),
    'category_id': id,
    'city_id': read('city_id'),
    ...location,
    'postal_code': storage.postalCode,
  });
  Future<Json> homepage([dynamic category = 0]) => get('homepage', {
    ...language,
    'user_id': read('user_id'),
    'city_id': read('city_id'),
    'cate_id': category,
    'cart_no': read('cart_no'),
    'temp_user_id': storage.tempUserId,
    ...location,
    'postal_code': storage.postalCode,
  });
  Future<Json> item(dynamic id) => get('item', {
    ...language,
    'user_id': read('user_id'),
    'store_id': id,
    ...location,
    'temp_user_id': storage.tempUserId,
  });
  Future<Json> city() => get('city', language);
  Future<Json> page() => get('page', language);
  Future<Json> makeStripePayment(Json query) =>
      get('makeStripePayment', {...query, ...language});
  Future<Json> my(dynamic id) => get('my', {'id': id, ...language});
  Future<Json> getLang([dynamic id = 0]) => get('getLang', {'lang_id': id});
  Future<Json> addToCart(Json payload) =>
      post('addToCart', payload, {'lang_id': read('lid')});
  Future<Json> cartCount(dynamic id) =>
      get('cartCount', {...language, 'cart_no': id});
  Future<Json> updateCart(dynamic id, dynamic type, {dynamic cartId}) =>
      get('updateCart/$id/$type', {
        'cart_no': storage.cartNo,
        if (cartId != null) 'cart_id': string(cartId),
        ...language,
        ...location,
      });
  Future<Json> getCart() =>
      get('getCart/${storage.cartNo}', {...language, ...location});
  Future<Json> getOffer() => get('getOffer/${storage.cartNo}', language);
  Future<Json> checkDeliveryRange(dynamic lat, dynamic lng) => get(
    'check-delivery-range/$lat/$lng',
    {...language, 'cart_no': storage.cartNo},
  );
  Future<Json> applyCoupen(dynamic id) =>
      get('applyCoupen/$id/${storage.cartNo}', {...language, ...location});
  Future<Json> removeOffer(dynamic id) =>
      get('removeOffer/$id/${storage.cartNo}', {...language, ...location});
  Future<Json> order(Json payload) => post('order', payload, location);
  Future<Json> login(Json payload) async => _saveSession(
    await post('login', {
      ...payload,
      'device_id': storage.deviceId,
      'client_platform': 'app',
    }),
  );
  Future<Json> logout() => post('logout', {
    'user_id': read('user_id'),
    'device_id': storage.deviceId,
    'client_platform': 'app',
  });
  Future<Json> signup(Json payload) async =>
      _saveSession(await post('signup', payload));

  Future<Json> _saveSession(Json response) async {
    if (response['msg'] == 'done' &&
        !truth(response['verification_required']) &&
        object(response['user'])['id'] != null) {
      for (final key in [
        'access_token',
        'token_type',
        'expires_at',
        'cart_no',
      ]) {
        if (response[key] != null) await storage.set(key, response[key]);
      }
    }
    return response;
  }

  Future<Json> forgot(Json payload) => post('forgot', payload);
  Future<Json> verify(Json payload) => post('verify', payload);
  Future<Json> updatePassword(Json payload) => post('updatePassword', payload);
  Future<Json> userInfo({dynamic store = 0, dynamic cart = 0}) => get(
    'userInfo',
    {'id': read('user_id'), 'store_id': store, 'cart_no': cart},
  );
  Future<Json> saveAddress(Json payload) => post('saveAddress', payload);
  Future<Json> cancelOrder(dynamic id) =>
      get('cancelOrder', {'id': id, ...language});
  Future<Json> rating(Json payload) => post('rating', payload);
  Future<Json> updateInfo(Json payload) =>
      post('updateInfo', payload, {'id': read('user_id')});
  Future<Json> updateProfilePhoto(List<int> bytes, String filename) async {
    final request =
        http.MultipartRequest('POST', uri('user/updateProfilePhoto'))
          ..headers.addAll(sessionHeaders)
          ..fields.addAll({'id': read('user_id'), 'user_id': read('user_id')})
          ..files.add(
            http.MultipartFile.fromBytes('image', bytes, filename: filename),
          );
    return decode(
      await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25)),
    );
  }

  Future<Json> runningOrder() => get('runningOrder', {'id': read('user_id')});
  Future<Json> orderDetail(dynamic id) =>
      get('orderDetail', {...language, 'order_id': id});
  Future<Json> getSearch(dynamic id) =>
      get('getSearch', {...language, 'item_id': id});
  Future<Json> verifyUser(dynamic id) => get('verifyUser', {'id': id});
}
