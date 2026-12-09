import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:delivery_flutter_new/config/app_config.dart';
import 'package:delivery_flutter_new/controllers/account_controller.dart';
import 'package:delivery_flutter_new/controllers/orders_controller.dart';
import 'package:delivery_flutter_new/controllers/wallet_controller.dart';
import 'package:delivery_flutter_new/models/delivery_order.dart';
import 'package:delivery_flutter_new/models/json.dart';
import 'package:delivery_flutter_new/services/api_service.dart';
import 'package:delivery_flutter_new/services/session_store.dart';

import 'fixtures.dart';

void main() {
  test('Montos del teclado español conservan los decimales', () {
    expect(inputAmount('120,50'), 120.50);
    expect(inputAmount('1.200,50'), 1200.50);
    expect(inputAmount('1,200.50'), 1200.50);
  });
  test(
    'Vista previa disponible no consulta el detalle privado antes de asignar',
    () async {
      final fixture = Fixture()..status = 1;
      final app = await fixture.app();
      final list = OrdersController(app);
      await list.load(home: true);
      final detail = OrderController(app, '21');
      await detail.load();
      expect(detail.order!.status, 1);
      expect(
        fixture.requests.where((r) => r.url.path.endsWith('/orderDetail')),
        isEmpty,
      );
      await app.setOnline(true);
      await list.accept(detail.order!);
      expect(app.previews.containsKey('21'), isFalse);
      await detail.load();
      expect(detail.order!.status, 3);
      list.dispose();
      detail.dispose();
      app.dispose();
    },
  );

  test('Login persiste token en bóveda y reabrir conserva la sesión', () async {
    final fixture = Fixture();
    final app = await fixture.app(authenticated: false);
    await app.login(' maria@example.test ', 'secreto-no-guardar');
    expect(app.session.authenticated, isTrue);
    expect(fixture.vault.value, 'new-token');
    expect(app.session.preferences.getKeys(), isNot(contains('access_token')));
    expect(app.session.preferences.getKeys(), isNot(contains('password')));
    final reopened = SessionStore(app.session.preferences, fixture.vault);
    await reopened.initialize();
    expect(reopened.authenticated, isTrue);
    await app.api.my();
    expect(fixture.requests.last.headers['Authorization'], 'Bearer new-token');
    expect(fixture.requests.last.headers['X-Dtodo-Token'], 'new-token');
    app.dispose();
  });
  test(
    '401 elimina sesión pero 500 y fallos transitorios la conservan',
    () async {
      final fixture = Fixture();
      final app = await fixture.app();
      fixture.intercept = (_) async =>
          http.Response('{"message":"Error del servidor"}', 500);
      await expectLater(app.api.my(), throwsA(isA<ApiException>()));
      expect(app.session.authenticated, isTrue);
      fixture.intercept = (_) async =>
          http.Response('{"message":"Inicia sesión para continuar."}', 401);
      await expectLater(app.api.my(), throwsA(isA<ApiException>()));
      expect(app.session.authenticated, isFalse);
      expect(fixture.vault.value, isNull);
      app.dispose();
    },
  );
  test('Endpoints conservan contratos de Ionic y envían Bearer', () async {
    final f = Fixture();
    final a = await f.app();
    await a.api.homepage(1);
    await a.api.my();
    await a.api.detail('21');
    await a.api.status(true);
    await a.api.accept('21');
    await a.api.decline('21');
    await a.api.startRide('21');
    await a.api.pickup('21', '123456');
    await a.api.complete({'order_id': 21, 'delivery_otp': '567890'});
    await a.api.earn();
    await a.api.profile();
    await a.api.updateLocation();
    await a.api.commission('21', 'repartidor');
    await a.api.createCredit({'amount': 10, 'method': 'bank_account'});
    await a.api.verifyCredit('charge-1');
    for (final request in f.requests) {
      expect(request.url.path, startsWith('/api/dboy/'));
      expect(request.headers['Authorization'], 'Bearer test-token');
    }
    final home = f.requests.first;
    expect(home.url.queryParameters['order_type'], '1');
    expect(home.url.queryParameters['lid'], '9');
    expect(home.url.queryParameters.containsKey('lat'), isFalse);
    final complete = f.requests.singleWhere(
      (r) => r.url.path.endsWith('/complete-order'),
    );
    expect(complete.method, 'POST');
    expect(jsonDecode(complete.body)['dboy_id'], '7');
    a.dispose();
  });
  test('No acepta pedido sin conexión o sin crédito', () async {
    final f = Fixture();
    final a = await f.app();
    final c = OrdersController(a);
    final order = DeliveryOrder(f.order);
    await expectLater(c.accept(order), throwsA(isA<ApiException>()));
    await a.setOnline(true);
    await a.session.setJson('summary', {
      'credit_usable': 0,
      'current_credit': 0,
    });
    await expectLater(c.accept(order), throwsA(isA<ApiException>()));
    expect(f.requests.where((r) => r.url.path.endsWith('/accept')), isEmpty);
    c.dispose();
    a.dispose();
  });
  test('Recojo, viaje y entrega validan OTP, monto y cambio', () async {
    final f = Fixture();
    final a = await f.app();
    final c = OrderController(a, '21');
    await c.load();
    await expectLater(c.start(), throwsA(isA<ApiException>()));
    await expectLater(c.pickup('x'), throwsA(isA<ApiException>()));
    final beforeCode = f.requests.length;
    await expectLater(c.pickup('12345'), throwsA(isA<ApiException>()));
    expect(f.requests.length, beforeCode);
    await c.pickup('123456');
    expect(c.order!.status, 4);
    await c.start();
    expect(f.requests.where((r) => r.url.path.endsWith('startRide')), isEmpty);
    await expectLater(
      c.complete(
        method: 'cash',
        paid: 10,
        otp: '567890',
        note: '',
        decision: 'repartidor',
      ),
      throwsA(isA<ApiException>()),
    );
    await expectLater(
      c.complete(
        method: 'cash',
        paid: 120,
        otp: '',
        note: '',
        decision: 'repartidor',
      ),
      throwsA(isA<ApiException>()),
    );
    await c.complete(
      method: 'cash',
      paid: 120,
      otp: '567890',
      note: 'Recibido',
      decision: 'repartidor',
    );
    expect(c.order!.status, 5);
    final request = f.requests.singleWhere(
      (r) => r.url.path.endsWith('complete-order'),
    );
    final payload = jsonDecode(request.body);
    expect(payload['change_return_amount'], 10);
    expect(payload['delivery_otp'], '567890');
    expect(payload['decision'], 'repartidor');
    c.dispose();
    a.dispose();
  });
  test('Error de negocio no cambia estado a entregado', () async {
    final f = Fixture()..status = 4;
    final a = await f.app();
    final c = OrderController(a, '21');
    await c.load();
    f.intercept = (r) async => r.url.path.endsWith('complete-order')
        ? http.Response('{"error":true,"message":"OTP incorrecto"}', 200)
        : null;
    expect(
      await c.run(
        () => c.complete(
          method: 'cash',
          paid: 120,
          otp: '111111',
          note: '',
          decision: 'repartidor',
        ),
      ),
      isFalse,
    );
    expect(c.order!.status, 4);
    c.dispose();
    a.dispose();
  });
  test(
    'Billetera conserva saldo y límites del servidor; tarjeta solo envía token',
    () async {
      final f = Fixture();
      final a = await f.app();
      final c = WalletController(a);
      await c.load();
      expect(c.data!['current_credit'], 100);
      expect(c.data!['max_recharge'], 400);
      await expectLater(
        c.create(500, 'bank_account'),
        throwsA(isA<ApiException>()),
      );
      expect(c.cardRechargeAvailable, isTrue);
      await expectLater(
        c.create(20, 'bank_account'),
        throwsA(isA<ApiException>()),
      );
      await expectLater(c.create(20, 'card'), throwsA(isA<ApiException>()));
      await c.create(
        20,
        'card',
        token: {'token': 'token-provider', 'device': 'device-provider'},
      );
      final payload = jsonDecode(f.requests.last.body);
      expect(payload['token_id'], 'token-provider');
      expect(payload.containsKey('card_number'), isFalse);
      expect(payload.containsKey('cvv2'), isFalse);
      await c.verify(c.payment!);
      c.dispose();
      a.dispose();
    },
  );
  test('Multipart usa los nombres profile_img y voucher del API', () async {
    final f = Fixture();
    final a = await f.app();
    await a.api.upload(
      'updateProfilePhoto',
      {'user_id': 7},
      'profile_img',
      [1, 2, 3],
      'perfil.jpg',
    );
    await a.api.upload(
      'register-credit-payment',
      {'order_id': 21, 'dboy_id': 7},
      'voucher',
      [1, 2, 3],
      'deposito.jpg',
    );
    expect(f.requests[0].body, contains('name="profile_img"'));
    expect(f.requests[1].body, contains('name="voucher"'));
    for (final r in f.requests) {
      expect(r.headers['Authorization'], 'Bearer test-token');
    }
    a.dispose();
  });
  test(
    'Recuperación usa código por correo y limpia sesión al cambiar contraseña',
    () async {
      final f = Fixture();
      final a = await f.app();
      final c = AccountController(a);
      expect(await c.requestReset('maria@example.test'), '7');
      await c.reset('7', '123456', 'clave-nueva');
      expect(jsonDecode(f.requests.last.body)['otp'], '123456');
      expect(a.session.authenticated, isFalse);
      c.dispose();
      a.dispose();
    },
  );
  test('Enlaces se construyen desde .env y codifican los parámetros', () {
    final config = AppConfig({
      'API_URL': 'https://nuevo.example/api/',
      'SITE_URL': 'https://nuevo.example/',
      'DELIVERY_API_PATH': 'rider/',
      'WHATSAPP_URL': 'https://wa.me/',
      'GOOGLE_MAPS_DIRECTIONS_URL': 'https://www.google.com/maps/dir/',
    });
    expect(config.apiUrl, 'https://nuevo.example/api/rider/');
    expect(config.site('TERMS_PATH', 'terms').host, 'nuevo.example');
    expect(
      config.whatsapp('+51 987 654 321', 'Pedido #21').queryParameters['text'],
      'Pedido #21',
    );
    expect(
      config.directions(-12, -75).queryParameters['destination'],
      '-12,-75',
    );
    expect(
      AppConfig.parse('API_URL="https://host/api?a=b"\n# comment')['API_URL'],
      'https://host/api?a=b',
    );
  });
}
