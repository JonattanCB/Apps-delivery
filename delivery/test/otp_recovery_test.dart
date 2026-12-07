import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:delivery_flutter_new/controllers/orders_controller.dart';
import 'package:delivery_flutter_new/services/api_service.dart';

import 'fixtures.dart';

void main() {
  test(
    'Respuesta perdida de recojo confirma el estado sin reenviar el código',
    () async {
      final f = Fixture();
      final app = await f.app();
      final c = OrderController(app, '21');
      await c.load();
      f.intercept = (r) async {
        if (r.url.path.endsWith('verify-pickup-otp')) {
          f.status = 4;
          f.pickupVerified = true;
          return http.Response('{"message":"server error"}', 500);
        }
        return null;
      };
      await c.pickup('0123');
      expect(c.order!.status, 4);
      expect(
        f.requests.where((r) => r.url.path.endsWith('verify-pickup-otp')),
        hasLength(1),
      );
      expect(
        jsonDecode(
          f.requests
              .lastWhere((r) => r.url.path.endsWith('verify-pickup-otp'))
              .body,
        )['otp'],
        '0123',
      );
      c.dispose();
      app.dispose();
    },
  );
  test(
    'Código rechazado conserva el estado y no se reenvía ni se oculta el error',
    () async {
      final f = Fixture();
      final app = await f.app();
      final c = OrderController(app, '21');
      await c.load();
      f.intercept = (r) async => r.url.path.endsWith('verify-pickup-otp')
          ? http.Response(
              jsonEncode({
                'error': true,
                'message': 'Código incorrecto',
                'order': f.order,
              }),
              422,
              headers: {'content-type': 'application/json; charset=utf-8'},
            )
          : null;
      await expectLater(c.pickup('1234'), throwsA(isA<ApiException>()));
      expect(c.order!.status, 3);
      expect(
        f.requests.where((r) => r.url.path.endsWith('orderDetail')),
        hasLength(1),
      );
      c.dispose();
      app.dispose();
    },
  );
  test('Entrega confirmada con respuesta perdida no vuelve a pedir código ni cobro', () async {
    final f = Fixture()
      ..status = 4
      ..pickupVerified = true;
    final app = await f.app();
    final c = OrderController(app, '21');
    await c.load();
    f.intercept = (r) async {
      if (r.url.path.endsWith('complete-order')) {
        f.status = 5;
        return http.Response('error', 502);
      }
      return null;
    };
    await c.complete(
      method: 'cash',
      paid: 120,
      otp: '5678',
      note: '',
      decision: 'repartidor',
    );
    expect(c.order!.status, 5);
    expect(c.order!.needsDeliveryOtp, false);
    expect(
      f.requests.where((r) => r.url.path.endsWith('complete-order')),
      hasLength(1),
    );
    c.dispose();
    app.dispose();
  });
  test(
    'Un error de servidor sin cambio confirmado no simula el recojo',
    () async {
      final f = Fixture();
      final app = await f.app();
      final c = OrderController(app, '21');
      await c.load();
      f.intercept = (r) async => r.url.path.endsWith('verify-pickup-otp')
          ? http.Response('{}', 500)
          : null;
      await expectLater(c.pickup('1234'), throwsA(isA<ApiException>()));
      expect(c.order!.status, 3);
      c.dispose();
      app.dispose();
    },
  );
  test(
    'Completar entrega solo con código OTP asume el total exacto a cobrar y limpia espacios',
    () async {
      final f = Fixture()
        ..status = 4
        ..pickupVerified = true;
      final app = await f.app();
      final c = OrderController(app, '21');
      await c.load();
      f.intercept = (r) async {
        if (r.url.path.endsWith('complete-order')) {
          final body = jsonDecode(r.body);
          expect(body['delivery_otp'], '833124');
          expect(body['customer_paid_amount'], c.order!.payable);
          f.status = 5;
          return http.Response(
            jsonEncode({
              'data': true,
              'order': f.order,
            }),
            200,
          );
        }
        return null;
      };
      await c.complete(
        method: 'cash',
        paid: 0,
        otp: ' 833 124 ',
        note: '',
        decision: 'repartidor',
      );
      expect(c.order!.status, 5);
      c.dispose();
      app.dispose();
    },
  );
}
