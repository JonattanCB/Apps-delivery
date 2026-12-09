import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/app_scope.dart';
import 'package:user_app_flutter/controllers/content_controller.dart';
import 'package:user_app_flutter/main.dart';
import 'package:user_app_flutter/models/json.dart';
import 'package:user_app_flutter/services/api_service.dart';
import 'package:user_app_flutter/views/checkout/payment_page.dart';

import 'fixtures.dart';

class CatalogFixture extends FixtureServer {
  @override
  Json get product => {
    ...super.product,
    'variants': [
      {'id': 1, 'unit': 'Personal', 'price': 10},
      {'id': 4, 'unit': 'Familiar', 'price': 25},
    ],
    'addon': [
      {
        'id': 1,
        'name': 'Extras',
        'display_name': 'Guarniciones',
        'req': 1,
        'selection_limit': 2,
        'free_limit': 1,
        'type': 0,
        'item': [
          {'id': 8, 'name': 'Papas', 'price': 5},
          {'id': 9, 'name': 'Camote', 'price': 4},
          {'id': 10, 'name': 'Yuca', 'price': 3},
        ],
      },
    ],
  };
}

void main() {
  test('La bienvenida descarta la campaña antigua y conserva los comercios locales', () {
    expect(
      ContentController.welcomeSlides([
        {'title': 'Entrega rápida en México'},
        {'title': 'Oferta'},
      ]),
      isEmpty,
    );
    expect(
      ContentController.welcomeSlides([
        {'title': 'Comida mexicana en Huancayo'},
      ]),
      hasLength(1),
    );
  });
  testWidgets(
    'La ficha envía la presentación adicional, cantidad y extras con el total correcto',
    (tester) async {
      final server = CatalogFixture()..quantity = 0;
      final app = await server.app();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(JalateApp(state: app, initialRoute: '/item/8/0'));
      await tester.pumpAndSettle();
      Future<void> tap(Finder target) async {
        await tester.scrollUntilVisible(
          target,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Agregar'));
      await tap(find.text('Familiar'));
      await tap(find.text('Camote'));
      await tap(find.text('Papas'));
      final yuca = find.ancestor(
        of: find.text('Yuca'),
        matching: find.byType(CheckboxListTile),
      );
      expect(tester.widget<CheckboxListTile>(yuca).onChanged, isNull);
      await tap(find.byTooltip('Agregar una unidad'));
      final submit = find.textContaining('58.00');
      expect(submit, findsOneWidget);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      final request = server.requests.singleWhere(
        (r) => r.url.path.endsWith('/addToCart'),
      );
      final body = object(jsonDecode(request.body));
      expect(body['qtype'], 4);
      expect(body['quantity'], 2);
      expect(body['addon'], [8, 9]);
      expect(body['price'], 25);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  test(
    'Las cantidades cobradas y los extras gratuitos concuerdan con el checkout',
    () {
      final cart = normalizeCart({
        'data': [
          {
            'price': 25,
            'qty': 2,
            'addon': [
              {'id': 8, 'price': 5, 'charged_price': 0, 'qty': 2},
              {'id': 8, 'price': 5, 'charged_price': 5, 'qty': 1},
            ],
          },
        ],
        'tax_value': 1,
        'tax_value_2': 2,
        'd_charges': 3,
      });
      expect(rows(rows(cart['data']).single['addon']), hasLength(2));
      expect(cart['item_total'], 55);
      expect(cart['total'], 61);
      expect(normalizeCart(cart), cart);
    },
  );
  test(
    'Quitar una unidad identifica su línea y protege los carritos anteriores',
    () async {
      final server = FixtureServer();
      final app = await server.app();
      final first = rows(server.cart['data']).first;
      final second = {...first, 'id': 200, 'qty': 3, 'qtype': 4};
      final cart = {
        'data': [first, second],
      };
      await expectLater(
        app.cart.update(cart, second, 0),
        throwsA(isA<ApiException>()),
      );
      expect(server.requests, isEmpty);
      await app.cart.update(
        {...cart, 'supports_cart_line_updates': true},
        second,
        0,
      );
      final deletes = server.requests.where(
        (r) => r.url.path.contains('/updateCart/'),
      );
      expect(deletes.single.url.queryParameters['cart_id'], '200');
    },
  );
  testWidgets('Openpay Perú muestra tarjeta habilitada y efectivo', (
    tester,
  ) async {
    final app = await FixtureServer().app();
    await app.storage.setJson('setting', {
      'openpay_enabled': 1,
      'openpay_merchant_id': 'merchant',
      'openpay_public_key': 'public',
    });
    await tester.pumpWidget(
      AppScope(
        state: app,
        child: const MaterialApp(home: PaymentPage(total: 20, wallet: 0)),
      ),
    );
    expect(find.textContaining('Openpay Perú'), findsOneWidget);
    expect(find.textContaining('SPEI'), findsNothing);
    expect(find.textContaining('Efectivo'), findsOneWidget);
  });
  test(
    'La verificación bancaria utiliza la URL segura de un pago pendiente',
    () {
      expect(
        bankVerificationUri('https://bank.example/verify', 'in_progress')?.host,
        'bank.example',
      );
      expect(
        bankVerificationUri('https://bank.example/verify', 'completed'),
        isNull,
      );
      expect(bankVerificationUri('javascript:alert(1)', 'in_progress'), isNull);
    },
  );
}
