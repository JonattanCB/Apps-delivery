import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:user_app_flutter/app/jalate_app.dart';
import 'package:user_app_flutter/models/json.dart';

import 'fixtures.dart';

class SwitchStoreServer extends FixtureServer {
  bool switched = false;
  bool failClear = false;
  SwitchStoreServer() {
    intercept = (request) async {
      if (failClear && request.url.path.contains('/updateCart/')) {
        return http.Response(
          '{"message":"No se pudo vaciar el carrito."}',
          500,
        );
      }
      if (request.url.path.endsWith('/addToCart')) switched = true;
      return null;
    };
  }
  @override
  Json get store => {...super.store, 'id': 9, 'name': 'Tienda abierta'};
  @override
  Json get product => {...super.product, 'id': 20, 'store_id': 9};
  @override
  Json get cart => {
    ...super.cart,
    'open': switched,
    'store_meta': switched
        ? store
        : {...store, 'id': 8, 'name': 'Tienda cerrada'},
    'data': quantity == 0
        ? []
        : [
            {
              'id': 100,
              'item_id': switched ? 20 : 10,
              'store_id': switched ? 9 : 8,
              'qty': quantity,
              'price': 80,
              'addon': [],
            },
          ],
  };
}

void main() {
  for (final action in [
    'Conservar carrito',
    'Cambiar de tienda',
    'Fallo al vaciar',
  ]) {
    testWidgets('Cambiar desde tienda cerrada: $action', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = SwitchStoreServer()
        ..failClear = action == 'Fallo al vaciar';
      final app = await server.app();
      await tester.pumpWidget(JalateApp(state: app, initialRoute: '/item/9/0'));
      await tester.pumpAndSettle();
      expect(find.text('¿Cambiar de tienda?'), findsNothing);
      expect(find.textContaining('Ver carrito ·'), findsNothing);
      await tester.ensureVisible(find.byIcon(Icons.add));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('¿Cambiar de tienda?'), findsOneWidget);
      await tester.tap(
        find.text(action == 'Conservar carrito' ? action : 'Cambiar de tienda'),
      );
      await tester.pumpAndSettle();
      final additions = server.requests.where(
        (r) => r.url.path.endsWith('/addToCart'),
      );
      if (action == 'Cambiar de tienda') {
        expect(additions.length, 1);
        expect(jsonDecode(additions.single.body)['id'], 20);
        expect(app.storage.get('cart_store_id'), '9');
        expect(server.quantity, 1);
        final clearedAt = server.requests.indexWhere(
          (r) => r.url.path.contains('/updateCart/10/0'),
        );
        expect(clearedAt, greaterThanOrEqualTo(0));
        expect(clearedAt, lessThan(server.requests.indexOf(additions.single)));
      } else {
        expect(additions, isEmpty);
        expect(app.storage.get('cart_store_id'), '8');
        expect(server.quantity, 1);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Carrito de tienda cerrada permite vaciar y no permite pagar', (
    tester,
  ) async {
    final server = SwitchStoreServer();
    await tester.pumpWidget(
      JalateApp(state: await server.app(), initialRoute: '/cart'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Esta tienda está cerrada'), findsOneWidget);
    expect(find.text('Vaciar'), findsOneWidget);
    final pay = find.widgetWithText(FilledButton, 'Tienda cerrada');
    expect(tester.widget<FilledButton>(pay).onPressed, isNull);
    expect(find.text('Mi Carrito'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
