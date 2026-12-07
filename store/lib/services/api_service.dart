import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/json.dart';
import '../models/alert_message.dart';
import 'session_store.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.status, this.data = const {}});
  final String message;
  final int? status;
  final Json data;
  @override
  String toString() => message;
}

class StoreApi {
  StoreApi(this.config, this.session, {http.Client? client})
    : client = client ?? http.Client();
  final AppConfig config;
  final SessionStore session;
  final http.Client client;
  Duration get timeout => Duration(
    seconds: config.integer('HTTP_TIMEOUT_SECONDS', 25).clamp(5, 120),
  );
  Json get context => {'lid': config.integer('LANGUAGE_ID', 9)};
  Map<String, String> get headers => {
    'Accept': 'application/json',
    if (present(session.token)) 'Authorization': 'Bearer ${session.token}',
    if (present(session.token)) 'X-Dtodo-Token': session.token!,
  };
  Uri uri(String path, [Json query = const {}]) => Uri.parse(config.apiUrl)
      .resolve(path)
      .replace(
        queryParameters: query.isEmpty
            ? null
            : query.map((k, v) => MapEntry(k, string(v))),
      );
  Future<Json> get(String path, [Json query = const {}]) =>
      request('GET', path, query: query);
  Future<Json> post(String path, Json payload, {Json query = const {}}) =>
      request('POST', path, query: query, payload: payload);
  Future<Json> request(
    String method,
    String path, {
    Json query = const {},
    Json payload = const {},
  }) async {
    try {
      final response = method == 'GET'
          ? await client
                .get(uri(path, query), headers: headers)
                .timeout(timeout)
          : await client
                .post(
                  uri(path, query),
                  headers: {...headers, 'Content-Type': 'application/json'},
                  body: jsonEncode(payload),
                )
                .timeout(timeout);
      return await decode(response);
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado. Intenta nuevamente.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No se pudo conectar. Revisa tu conexión e intenta nuevamente.',
      );
    }
  }

  Future<Json> decode(http.Response response) async {
    if (response.statusCode == 401) await session.clear();
    Json data;
    try {
      data = object(jsonDecode(utf8.decode(response.bodyBytes)));
    } catch (_) {
      throw ApiException(
        'El servidor devolvió una respuesta no válida.',
        status: response.statusCode,
      );
    }
    final error = data['error'];
    final hasError =
        error == true ||
        (error is String &&
            error.isNotEmpty &&
            error != '0' &&
            error != 'false');
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        hasError ||
        data['success'] == false ||
        data['msg'] == 'error' ||
        data['data'] == 'error') {
      throw ApiException(
        alertMessageEs(data),
        status: response.statusCode,
        data: data,
      );
    }
    return data;
  }

  Future<Json> upload(
    String path,
    Json fields,
    String fileField,
    List<int> bytes,
    String filename, {
    Json query = const {},
  }) async {
    final request = http.MultipartRequest('POST', uri(path, query))
      ..headers.addAll(headers);
    for (final entry in fields.entries) {
      if (entry.value is List) {
        final values = entry.value as List;
        for (var i = 0; i < values.length; i++) {
          request.fields['${entry.key}[$i]'] = string(values[i]);
        }
      } else {
        request.fields[entry.key] = entry.value is Map
            ? jsonEncode(entry.value)
            : string(entry.value);
      }
    }
    request.files.add(
      http.MultipartFile.fromBytes(fileField, bytes, filename: filename),
    );
    try {
      return await decode(
        await client
            .send(request)
            .then(http.Response.fromStream)
            .timeout(timeout),
      );
    } on TimeoutException {
      throw const ApiException('Se agotó el tiempo para subir la imagen.');
    } on http.ClientException {
      throw const ApiException(
        'No se pudo subir la imagen. Revisa tu conexión.',
      );
    }
  }

  Future<Json> locale() =>
      get('getLang', {'lang_id': config.integer('LANGUAGE_ID', 9)});
  Future<Json> homepage() =>
      get('homepage', {...context, 'id': session.id, 'status': 0});
  Future<Json> profile() => get('userInfo/${session.id}');
  Future<Json> availability(bool open) =>
      get('storeOpen/${open ? 0 : 1}', {'user_id': session.id});
  Future<Json> orders() => homepage();
  Future<Json> process(String id, int status, {String? courier}) =>
      get('orderProcess', {'id': id, 'status': status, 'dboy': ?courier});
  Future<Json> pickup(String id, String otp) => post('verify-pickup-otp', {
    'store_id': session.id,
    'order_id': id,
    'otp': otp,
  });
  Future<Json> couriers(String order) => get('getDboy', {'id': order});
  Future<Json> catalog() =>
      get('getItem', {...context, 'store_id': session.id, 'for_store': true});
  Future<Json> categories() =>
      get('getCate', {...context, 'store_id': session.id});
  Future<Json> saveCategory(Json fields) =>
      post('category/save', {...fields, 'store_id': session.id});
  Future<Json> deleteCategory(String id) =>
      post('category/delete', {'id': id, 'store_id': session.id});
  Future<Json> productStatus(String id, bool active) =>
      get('changeStatus', {'id': id, 'status': active ? 0 : 1});
  Future<Json> deleteProduct(String id) =>
      post('product/delete', {'item_id': id, 'store_id': session.id});
  Future<Json> addons(String id) =>
      get('product/addons', {'store_id': session.id, 'item_id': id});
  Future<Json> saveAddons(String id, List<Json> groups) => post(
    'product/addons',
    {'store_id': session.id, 'item_id': id, 'groups': groups},
  );
  Future<Json> saveProduct(
    Json fields, {
    String? id,
    List<int>? photo,
    String filename = 'product.jpg',
  }) {
    final query = {'store_id': session.id, 'type': id ?? 'add'};
    return photo == null
        ? post('addProduct', fields, query: query)
        : upload('addProduct', fields, 'file', photo, filename, query: query);
  }

  Future<Json> updateProfile(Json fields) =>
      post('updateInfo', fields, query: {'user_id': session.id});
  Future<Json> updatePhoto(List<int> bytes, String filename) => upload(
    'updateProfilePhoto',
    {'user_id': session.id},
    'file',
    bytes,
    filename,
  );
  Future<Json> plans() => get('myPlan', {...context, 'user_id': session.id});
  Future<Json> renew(String plan, {int method = 3, String reference = ''}) =>
      post('renew', {
        'plan_id': plan,
        'user_id': session.id,
        'payment_method': method,
        'notes': reference,
      });
  Future<Json> signup(Json fields) =>
      post('signup', {'data': fields, 'payment_method': 0});
  Future<Json> resetRequest(String email) =>
      post('forgot', {'email': email.trim()});
  Future<Json> resetPassword(String id, String otp, String password) =>
      post('updatePassword', {
        'user_id': id,
        'otp': otp,
        'password': password,
        'password_confirmation': password,
      });
  void close() => client.close();
}
