import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:store/config/app_config.dart';
import 'package:store/controllers/account_controller.dart';
import 'package:store/controllers/addons_controller.dart';
import 'package:store/controllers/auth_controller.dart';
import 'package:store/controllers/catalog_controller.dart';
import 'package:store/controllers/couriers_controller.dart';
import 'package:store/controllers/orders_controller.dart';
import 'package:store/models/json.dart';
import 'package:store/models/product.dart';
import 'package:store/models/schedule.dart';
import 'package:store/models/store_order.dart';
import 'package:store/services/api_service.dart';

import 'fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('env parser and store prefix preserve the configured backend', () {
    final c = AppConfig(
      AppConfig.parse(
        '# prueba\nAPI_URL="https://example.test/api"\nSITE_URL=https://example.test\nSTORE_API_PATH=store/\n',
      ),
    );
    expect(c.apiUrl, 'https://example.test/api/store/');
    expect(
      () => AppConfig({
        'API_URL': 'file:///tmp',
        'SITE_URL': 'https://example.test',
      }),
      throwsFormatException,
    );
  });
  test(
    'only a valid token creates a session and private fields are not persisted',
    () async {
      final f = await Fixture.create(authenticated: false);
      await f.app.login('tienda@example.test', 'clave-segura');
      expect(f.vault.value, 'fixture-token');
      await f.app.session.saveUser({
        'id': 7,
        'name': 'Tienda',
        'password': 'no guardar',
        'shw_password': 'no guardar',
        'stripe_skey': 'no guardar',
      });
      expect(f.app.session.user.keys, unorderedEquals(['id', 'name']));
      await f.app.logout();
      expect(f.app.session.authenticated, false);
      expect(f.vault.value, isNull);
      f.app.dispose();
    },
  );
  test('login errors do not create a session', () async {
    final f = await Fixture.create(authenticated: false);
    expect(
      () => f.app.login('correo', 'incorrecta'),
      throwsA(isA<ApiException>()),
    );
    await Future<void>.delayed(Duration.zero);
    expect(f.app.session.authenticated, false);
    f.app.dispose();
  });
  test('500 and malformed JSON preserve the session; 401 removes it', () async {
    var status = 500;
    final f = await Fixture.create(
      handler: (_) async => http.Response(
        status == 502
            ? '<html>bad</html>'
            : jsonEncode({'message': 'Error del servidor'}),
        status,
      ),
    );
    await expectLater(f.app.api.homepage(), throwsA(isA<ApiException>()));
    expect(f.app.session.authenticated, true);
    status = 502;
    await expectLater(f.app.api.homepage(), throwsA(isA<ApiException>()));
    expect(f.app.session.authenticated, true);
    status = 401;
    await expectLater(f.app.api.homepage(), throwsA(isA<ApiException>()));
    expect(f.app.session.authenticated, false);
    f.app.dispose();
  });
  test(
    'requests preserve methods, ids, language and Bearer authorization',
    () async {
      final f = await Fixture.create();
      await f.app.api.homepage();
      final home = f.requests.last;
      expect(home.url.queryParameters, containsPair('id', '7'));
      expect(home.url.queryParameters, containsPair('lid', '9'));
      expect(home.headers['Authorization'], 'Bearer fixture-token');
      expect(home.headers['X-Dtodo-Token'], 'fixture-token');
      await f.app.api.process('101', 3, courier: '20');
      expect(f.requests.last.method, 'GET');
      expect(f.requests.last.url.queryParameters, containsPair('dboy', '20'));
      await f.app.api.pickup('102', '654321');
      expect(f.requests.last.method, 'POST');
      expect(jsonDecode(f.requests.last.body), containsPair('store_id', '7'));
      f.app.dispose();
    },
  );
  test(
    'products serialize all presentations, not only three legacy sizes',
    () async {
      final f = await Fixture.create();
      final c = CatalogController(f.app);
      await c.save({
        'name': 'Producto',
        'category_id': 1,
      }, List.generate(5, (i) => PriceVariant('Tamaño $i', i + 1)));
      final q = f.requests.last;
      expect(q.url.queryParameters['type'], 'add');
      expect(q.url.queryParameters['store_id'], '7');
      expect((jsonDecode(q.body)['variant_unit'] as List).length, 5);
      await expectLater(
        c.save({'name': 'Producto', 'category_id': 1}, [PriceVariant('', 0)]),
        throwsA(isA<ApiException>()),
      );
      c.dispose();
      f.app.dispose();
    },
  );
  test(
    'multipart uses file and preserves query identity and array fields',
    () async {
      final f = await Fixture.create();
      await f.app.api.saveProduct(
        {
          'name': 'Producto',
          'variant_unit': ['Personal'],
          'variant_price': [12],
        },
        photo: [1, 2, 3],
        filename: 'menu.jpg',
      );
      final request = f.requests.last;
      expect(request.headers['Authorization'], 'Bearer fixture-token');
      expect(request.headers['Content-Type'], contains('multipart/form-data'));
      expect(request.body, contains('name="file"; filename="menu.jpg"'));
      expect(request.body, contains('name="variant_unit[0]"'));
      expect(request.url.queryParameters['store_id'], '7');
      f.app.dispose();
    },
  );
  test('catalog retains inactive products and can reactivate them', () async {
    final f = await Fixture.create();
    final c = CatalogController(f.app);
    expect(await c.load(), true);
    final p = c.products.firstWhere((p) => p.id == '11');
    expect(p.active, false);
    await c.toggle(p);
    expect(c.products.firstWhere((p) => p.id == '11').active, true);
    c.dispose();
    f.app.dispose();
  });
  test(
    'cash pickup code is shown by the store and validated by the rider',
    () async {
      final f = await Fixture.create();
      final c = OrdersController(f.app);
      await c.load();
      final o = c.find('102')!;
      expect(o.pickupCode, '654321');
      expect(o.showPickupCode, true);
      o.data['status'] = 3;
      expect(o.showPickupCode, true);
      o.data['pickup_otp_verified'] = true;
      expect(o.showPickupCode, false);
      await expectLater(c.process(o, 5), throwsA(isA<ApiException>()));
      c.dispose();
      f.app.dispose();
    },
  );
  test('an order never transitions after an API business error', () async {
    final f = await Fixture.create(
      handler: (_) async => http.Response(
        jsonEncode({'error': true, 'message': 'No se pudo cambiar el pedido.'}),
        200,
      ),
    );
    final c = OrdersController(f.app);
    final o = StoreOrder({'id': 101, 'status': 0});
    await expectLater(c.process(o, 1), throwsA(isA<ApiException>()));
    expect(o.status, 0);
    c.dispose();
    f.app.dispose();
  });
  test('confirmed customer pickup moves to completed through the store API', () async {
    final order = {'id': 22, 'status': 1, 'otp': 2, 'pay': 1};
    final f = await Fixture.create(handler: (request) async {
      if (request.url.path.endsWith('orderProcess')) {
        expect(request.url.queryParameters['id'], '22');
        expect(request.url.queryParameters['status'], '5');
        order['status'] = 5;
        return http.Response(jsonEncode({'data': 5}), 200);
      }
      return http.Response(jsonEncode({
        'data': [if (order['status'] == 1) order],
        'complete': [if (order['status'] == 5) order],
      }), 200);
    });
    final c = OrdersController(f.app);
    await c.load();
    final pickup = c.current.single;
    expect(pickup.showPickupCode, false);
    await expectLater(c.process(pickup, 3, courier: '20'), throwsA(isA<ApiException>()));
    await c.process(pickup, 5);
    expect(c.current, isEmpty);
    expect(c.completed.single.id, '22');
    await expectLater(c.process(c.completed.single, 5), throwsA(isA<ApiException>()));
    c.dispose();
    f.app.dispose();
  });
  test('schedules preserve seven days and two shifts without unrelated profile fields', () async {
    expect(ScheduleDay.all.length, 7);
    final values = {
      's_open_time': '09:00',
      's_close_time': '14:00',
      'a_s_open_time': '18:00',
      'a_s_close_time': '22:00',
      'name': 'never overwrite',
    };
    expect(ScheduleDay.validate(values), isNull);
    expect(ScheduleDay.validate({'m_open_time': '09:00'}), isNotNull);
    expect(ScheduleDay.onlyTimes(values).containsKey('name'), false);
    final f = await Fixture.create();
    final c = AccountController(f.app);
    await c.saveSchedule(values);
    final request = f.requests.last;
    expect(request.url.queryParameters['user_id'], '7');
    expect(jsonDecode(request.body).keys, hasLength(28));
    c.dispose();
    f.app.dispose();
  });
  test(
    'plan requests send no client-calculated price or payment confirmation',
    () async {
      final f = await Fixture.create();
      await f.app.api.renew('2', reference: 'Referencia de prueba');
      final body = object(jsonDecode(f.requests.last.body));
      expect(body['payment_method'], 3);
      expect(body.containsKey('amount'), false);
      expect(body.containsKey('payment_id'), false);
      f.app.dispose();
    },
  );
  test(
    'password reset carries OTP and clears the local token only after success',
    () async {
      final f = await Fixture.create();
      final c = AccountController(f.app);
      final id = await c.requestReset('tienda@example.test');
      await c.reset(id, '123456', 'NuevaClave123!');
      expect(jsonDecode(f.requests.last.body), containsPair('otp', '123456'));
      expect(f.app.session.authenticated, false);
      c.dispose();
      f.app.dispose();
    },
  );
  test('signup submits the original nested data contract without pretending activation', () async {
    final f = await Fixture.create(authenticated: false);
    final c = AuthController(f.app);
    await c.signup({
      'name': 'Tienda',
      'email': 'registro@example.test',
      'password': 'ClaveSegura123!',
    });
    expect(jsonDecode(f.requests.last.body)['data']['name'], 'Tienda');
    expect(f.app.session.authenticated, false);
    expect(f.app.session.preferences.getKeys(), isEmpty);
    c.dispose();
    f.app.dispose();
  });
  test(
    'merchant may offer multiple addons even when the customer chooses one',
    () async {
      final f = await Fixture.create();
      final c = AddonsController(f.app, '10');
      final group = <String, dynamic>{
        'id': 1,
        'type': 1,
        'options': [
          {'id': 11, 'selected': true},
          {'id': 12, 'selected': false},
        ],
      };
      c.select(group, rows(group['options']).last, true);
      expect(rows(group['options']).every((o) => truth(o['selected'])), true);
      await c.save([
        {
          'id': 1,
          'selected': [11, 12],
          'selection_limit': 1,
          'free_limit': 0,
        },
      ]);
      expect(jsonDecode(f.requests.last.body)['groups'][0]['selected'], [
        11,
        12,
      ]);
      c.dispose();
      f.app.dispose();
    },
  );
  test('only public settings needed by this app are cached', () async {
    final f = await Fixture.create();
    await f.app.cache({
      'setting': {
        'currency': 'S/ ',
        's_push_app_id': 'public-id',
        'phone': '999111222',
        'stripe_skey': 'never persist',
        's_push_api_key': 'never persist',
        'unrelated_setting': 'ignored',
      },
    });
    expect(
      f.app.settings.keys,
      unorderedEquals(['currency', 's_push_app_id', 'phone']),
    );
    f.app.dispose();
  });
  test('courier assignment only accepts listed couriers and revalidates order state', () async {
    final f = await Fixture.create();
    final c = CouriersController(f.app, '102');
    expect(await c.load(), true);
    await expectLater(c.assign('999'), throwsA(isA<ApiException>()));
    await c.assign('20');
    final assignment = f.requests.lastWhere(
      (r) => r.url.path.endsWith('orderProcess'),
    );
    expect(assignment.url.queryParameters, containsPair('dboy', '20'));
    await expectLater(c.assign('20'), throwsA(isA<ApiException>()));
    c.dispose();
    f.app.dispose();
  });
}
