import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:user_app_flutter/config/app_config.dart';
import 'package:user_app_flutter/controllers/auth_controller.dart';
import 'package:user_app_flutter/controllers/app_controller.dart';
import 'package:user_app_flutter/services/api_service.dart';
import 'package:user_app_flutter/services/storage_service.dart';

void main() {
  test(
    'Una sesión antigua sin token no aparece conectada ni elimina el carrito',
    () async {
      SharedPreferences.setMockInitialValues({
        'user_id': '7',
        'user_data': '{"id":7}',
        'cart_no': '42',
      });
      final storage = AppStorage(await SharedPreferences.getInstance());
      final config = AppConfig({'API_URL': 'https://server.example/api/'});
      await AppController(config, storage, Api(config, storage)).initialize();
      expect(storage.authenticated, isFalse);
      expect(storage.cartNo, '42');
    },
  );

  test('Pedidos, cambios de cuenta y subida de foto envían el token', () async {
    SharedPreferences.setMockInitialValues({
      'user_id': '7',
      'access_token': 'session-test',
    });
    final storage = AppStorage(await SharedPreferences.getInstance());
    final paths = <String>[];
    final api = Api(
      AppConfig({'API_URL': 'https://server.example/api/'}),
      storage,
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer session-test');
        expect(request.headers['X-Dtodo-Token'], 'session-test');
        paths.add(request.url.path);
        return http.Response('{"data":[],"msg":"done"}', 200);
      }),
    );
    await api.my(7);
    await api.runningOrder();
    await api.addToCart({'id': 10});
    await api.updateInfo({'name': 'Prueba'});
    await api.updateProfilePhoto([1, 2, 3], 'perfil.jpg');
    expect(
      paths,
      containsAll([
        '/api/my',
        '/api/runningOrder',
        '/api/addToCart',
        '/api/updateInfo',
        '/api/user/updateProfilePhoto',
      ]),
    );
  });

  for (final endpoint in ['signup', 'login']) {
    test(
      '$endpoint conserva sesión antes de consultar carrito y después de reabrir',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = AppStorage(await SharedPreferences.getInstance());
        final config = AppConfig({'API_URL': 'https://server.example/api/'});
        final client = MockClient((request) async {
          if (request.url.path == '/api/$endpoint') {
            return http.Response(
              jsonEncode({
                'msg': 'done',
                'user': {'id': 7},
                'access_token': 'test-session',
                'cart_no': 'api_customer_7',
              }),
              200,
            );
          }
          expect(request.headers['Authorization'], 'Bearer test-session');
          expect(request.url.path, '/api/getCart/api_customer_7');
          return http.Response('{"data":{"data":[]}}', 200);
        });
        final api = Api(config, storage, client: client);
        final auth = AuthController(api, (user) async {
          expect(storage.get('access_token'), 'test-session');
          await storage.set('user_id', user['id']);
        });
        if (endpoint == 'signup') {
          await auth.signup({});
        } else {
          await auth.login({});
        }
        expect(storage.authenticated, isTrue);
        await api.getCart();
        final reopened = AppStorage(await SharedPreferences.getInstance());
        await reopened.initialize();
        await Api(config, reopened, client: client).getCart();
      },
    );
  }
  test('Registro pendiente de verificación no inicia sesión', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = AppStorage(await SharedPreferences.getInstance());
    final api = Api(
      AppConfig({'API_URL': 'https://server.example/api/'}),
      storage,
      client: MockClient(
        (_) async => http.Response(
          '{"msg":"done","verification_required":true,"user":{"id":7}}',
          200,
        ),
      ),
    );
    var signedIn = false;
    await AuthController(api, (_) async {
      signedIn = true;
    }).signup({});
    expect(signedIn, isFalse);
    expect(storage.has('access_token'), isFalse);
  });
}
