import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:user_app_flutter/services/api_service.dart';
import 'package:user_app_flutter/config/app_config.dart';
import 'package:user_app_flutter/services/storage_service.dart';

void main() {
  late Api api;
  late AppStorage storage;
  late List<http.Request> requests;
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'lid': '0',
      'user_id': '7',
      'city_id': '3',
      'cart_no': '42',
      'temp_user_id': '9',
      'current_lat': '17.2',
      'current_lng': '-100.1',
      'current_add': 'Calle Perú 40900',
      'jalate_device_id': 'app-fixed',
    });
    storage = AppStorage(await SharedPreferences.getInstance());
    requests = [];
    api = Api(
      AppConfig({'API_URL': 'https://server.example/api/'}),
      storage,
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{"msg":"done","data":[]}', 200);
      }),
    );
  });
  test('Los endpoints conservan nombres, métodos y parámetros del servidor original', () async {
    final cases = <(String, String, Future<dynamic> Function())>[
      ('GET', 'welcome', api.welcome),
      ('GET', 'getStore', () => api.getStore(2)),
      ('GET', 'homepage', () => api.homepage(4)),
      ('GET', 'item', () => api.item(8)),
      ('GET', 'city', api.city),
      ('GET', 'page', api.page),
      ('GET', 'makeStripePayment', () => api.makeStripePayment({'token': 'x'})),
      ('GET', 'my', () => api.my(7)),
      ('GET', 'getLang', () => api.getLang(0)),
      (
        'POST',
        'addToCart',
        () => api.addToCart({
          'id': 8,
          'addon': [1, 2],
        }),
      ),
      ('GET', 'cartCount', () => api.cartCount(42)),
      ('GET', 'updateCart/8/0', () => api.updateCart(8, 0)),
      ('GET', 'getCart/42', api.getCart),
      ('GET', 'getOffer/42', api.getOffer),
      (
        'GET',
        'check-delivery-range/17.2/-100.1',
        () => api.checkDeliveryRange('17.2', '-100.1'),
      ),
      ('GET', 'applyCoupen/2/42', () => api.applyCoupen(2)),
      ('GET', 'removeOffer/2/42', () => api.removeOffer(2)),
      ('POST', 'order', () => api.order({'user_id': '7'})),
      (
        'POST',
        'login',
        () => api.login({'email': 'a+b@example.test', 'password': 'p&x'}),
      ),
      ('POST', 'logout', api.logout),
      ('POST', 'signup', () => api.signup({'name': 'María'})),
      ('POST', 'forgot', () => api.forgot({'email': 'a@example.test'})),
      ('POST', 'verify', () => api.verify({'otp': '1234'})),
      ('POST', 'updatePassword', () => api.updatePassword({'user_id': 7})),
      ('GET', 'userInfo', () => api.userInfo(store: 8, cart: 42)),
      (
        'POST',
        'saveAddress',
        () => api.saveAddress({'address': 'Calle Perú & México #1'}),
      ),
      ('GET', 'cancelOrder', () => api.cancelOrder(11)),
      ('POST', 'rating', () => api.rating({'star': 5})),
      ('POST', 'updateInfo', () => api.updateInfo({'name': 'María'})),
      ('GET', 'runningOrder', api.runningOrder),
      ('GET', 'orderDetail', () => api.orderDetail(11)),
      ('GET', 'getSearch', () => api.getSearch(2)),
      ('GET', 'verifyUser', () => api.verifyUser(7)),
      (
        'POST',
        'account-deletion',
        () => api.post('account-deletion', {
          'password': 'actual',
          'confirm': true,
        }),
      ),
    ];
    for (final item in cases) {
      await item.$3();
      final request = requests.last;
      expect(request.method, item.$1, reason: item.$2);
      expect(request.url.path, '/api/${item.$2}', reason: item.$2);
      expect(request.url.host, 'server.example');
    }
    final homepage = requests.firstWhere((r) => r.url.path == '/api/homepage');
    expect(homepage.url.queryParameters, {
      'lid': '0',
      'user_id': '7',
      'city_id': '3',
      'cate_id': '4',
      'cart_no': '42',
      'temp_user_id': '9',
      'lat': '17.2',
      'lng': '-100.1',
      'postal_code': '40900',
    });
    final coupon = requests.firstWhere(
      (r) => r.url.path == '/api/applyCoupen/2/42',
    );
    expect(coupon.url.queryParameters, {
      'lid': '0',
      'lat': '17.2',
      'lng': '-100.1',
    });
    final login = requests.firstWhere((r) => r.url.path == '/api/login');
    expect(jsonDecode(login.body), {
      'email': 'a+b@example.test',
      'password': 'p&x',
      'device_id': 'app-fixed',
      'client_platform': 'app',
    });
    final logout = requests.firstWhere((r) => r.url.path == '/api/logout');
    expect(jsonDecode(logout.body), {
      'user_id': '7',
      'device_id': 'app-fixed',
      'client_platform': 'app',
    });
  });
  test('Cambiar API_URL mueve todas las peticiones y los recursos al nuevo servidor', () async {
    final config = AppConfig({'API_URL': 'https://nuevo.example/api'});
    final api = Api(
      config,
      storage,
      client: MockClient((r) async {
        expect(r.url.host, 'nuevo.example');
        return http.Response('{}', 200);
      }),
    );
    await api.welcome();
    await api.getCart();
    await api.login({'email': 'a'});
    expect(
      config.assetUrl('/upload/store/a.png'),
      'https://nuevo.example/upload/store/a.png',
    );
    expect(
      Uri.parse(config.siteUrl)
          .resolve('thank-you/8/payment-instructions.pdf')
          .toString(),
      'https://nuevo.example/thank-you/8/payment-instructions.pdf',
    );
    expect(config.assetUrl('assets/brand/logo.png'), 'assets/brand/logo.png');
    expect(
      config.assetUrl('http://cdn.example/image.png'),
      'https://cdn.example/image.png',
    );
    expect(
      config.assetUrl('//cdn.example/image.png'),
      'https://cdn.example/image.png',
    );
  });
  test(
    'El backend local conserva HTTP y el puerto en API e imágenes',
    () async {
      final config = AppConfig({'API_URL': 'http://192.168.18.31:8000/api/'});
      final localApi = Api(
        config,
        storage,
        client: MockClient((request) async {
          expect(
            request.url.toString(),
            'http://192.168.18.31:8000/api/welcome?lang_id=0',
          );
          return http.Response(
            jsonEncode({
              'data': [
                {'img': 'http://192.168.18.31:8000/upload/welcome/slide.jpg'},
              ],
            }),
            200,
          );
        }),
      );
      final response = await localApi.welcome();
      final image = response['data'][0]['img'];
      expect(config.assetUrl(image), image);
      expect(config.assetUrl('/upload/welcome/slide.jpg'), image);
      expect(
        config.assetUrl('//192.168.18.31:8000/upload/welcome/slide.jpg'),
        image,
      );
      expect(config.siteUrl, 'http://192.168.18.31:8000/');
    },
  );
  test(
    'Los errores HTTP y respuestas inválidas no se tratan como éxito',
    () async {
      final failed = Api(
        api.config,
        storage,
        client: MockClient(
          (_) async => http.Response('{"message":"Sin cobertura"}', 422),
        ),
      );
      await expectLater(
        failed.getCart(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'mensaje',
            'Sin cobertura',
          ),
        ),
      );
      final html = Api(
        api.config,
        storage,
        client: MockClient(
          (_) async => http.Response('<html>error</html>', 200),
        ),
      );
      await expectLater(html.welcome(), throwsA(isA<ApiException>()));
    },
  );
  test(
    'La foto de perfil conserva la carga multipart con id, user_id e image',
    () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/user/updateProfilePhoto');
        expect(request.method, 'POST');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data'),
        );
        expect(request.body, contains('name="id"'));
        expect(request.body, contains('name="user_id"'));
        expect(request.body, contains('name="image"; filename="foto.jpg"'));
        return http.Response('{"success":true}', 200);
      });
      await Api(
        api.config,
        storage,
        client: client,
      ).updateProfilePhoto([1, 2, 3], 'foto.jpg');
    },
  );
}
