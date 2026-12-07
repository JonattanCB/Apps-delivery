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

class DeliveryApi {
  DeliveryApi(this.config, this.session, {http.Client? client})
    : client = client ?? http.Client();
  final AppConfig config;
  final SessionStore session;
  final http.Client client;
  Duration get timeout =>
      Duration(seconds: config.integer('HTTP_TIMEOUT_SECONDS', 25));
  Map<String, String> get headers => {
    'Accept': 'application/json',
    if (present(session.token)) 'Authorization': 'Bearer ${session.token}',
    if (present(session.token)) 'X-Dtodo-Token': session.token!,
  };
  Json get context => {
    'lid': config.integer('LANGUAGE_ID', 9),
    ...session.location,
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
        'El servidor tardó demasiado en responder. Intenta nuevamente.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No pudimos conectar con el servidor. Revisa tu conexión.',
      );
    }
  }

  Future<Json> decode(http.Response response) async {
    if (response.statusCode == 401) await session.clear();
    Json data;
    try {
      data = object(jsonDecode(utf8.decode(response.bodyBytes)));
    } catch (_) {
      throw const ApiException('El servidor devolvió una respuesta no válida.');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        truth(data['error']) ||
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
    String filename,
  ) async {
    final request = http.MultipartRequest('POST', uri(path))
      ..headers.addAll(headers)
      ..fields.addAll(fields.map((k, v) => MapEntry(k, string(v))))
      ..files.add(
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
  Future<Json> homepage(int type) => get('homepage', {
    ...context,
    'dboy_id': session.id,
    'status': 3,
    'order_type': type,
  });
  Future<Json> my() => get('my', {...context, 'id': session.id});
  Future<Json> detail(String id) =>
      get('orderDetail', {...context, 'order_id': id, 'dboy_id': session.id});
  Future<Json> status(bool online) => get('setStatus', {
    ...context,
    'id': session.id,
    'online': online ? 1 : 0,
  });
  Future<Json> accept(String id) => get('accept', {
    ...context,
    'dboy_id': session.id,
    'order_id': id,
    'status': 3,
  });
  Future<Json> decline(String id) =>
      get('decline', {...context, 'id': id, 'dboy_id': session.id});
  Future<Json> startRide(String id) => get('startRide', {
    ...context,
    'id': id,
    'dboy_id': session.id,
    'status': 4,
  });
  Future<Json> pickup(String id, String otp) => post('verify-pickup-otp', {
    ...context,
    'order_id': id,
    'dboy_id': session.id,
    'otp': otp,
  });
  Future<Json> complete(Json data) =>
      post('complete-order', {...context, ...data, 'dboy_id': session.id});
  Future<Json> earn() => get('earn', {'id': session.id});
  Future<Json> profile() => get('userInfo/${session.id}');
  Future<Json> updateLocation() =>
      post('updateLocation', {'user_id': session.id, ...session.location});
  Future<Json> createCredit(Json payload) =>
      post('create-credit-payment', {...payload, 'dboy_id': session.id});
  Future<Json> verifyCredit(String charge) => post('verify-credit-payment', {
    'dboy_id': session.id,
    'charge_id': charge,
  });
  Future<Json> commission(String order, String decision) => post(
    'commission-action',
    {'dboy_id': session.id, 'order_id': order, 'decision': decision},
  );
  void close() => client.close();
}
