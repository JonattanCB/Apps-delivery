import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:user_app_flutter/app/jalate_app.dart';
import 'package:user_app_flutter/models/json.dart';
import 'package:user_app_flutter/views/widgets/app_widgets.dart';

import 'fixtures.dart';

class LogoCartServer extends FixtureServer {
  @override
  Json get cart => {
    ...super.cart,
    'store_meta': {
      'id': 8,
      'name': 'Taquería El Buen Sabor',
      'logo': 'assets/res.png',
    },
  };
}

void main() {
  testWidgets('Carrito muestra el logo enviado por la tienda', (tester) async {
    await tester.pumpWidget(
      JalateApp(state: await LogoCartServer().app(), initialRoute: '/cart'),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is AppImage && w.source == 'assets/res.png',
      ),
      findsOneWidget,
    );
    expect(find.text('Taquería El Buen Sabor'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Botones de pedidos tienen el mismo ancho y altura', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = FixtureServer();
    server.intercept = (request) async => request.url.path.endsWith('/my')
        ? http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 21,
                  'store': 'Taquería El Buen Sabor',
                  'st': 1,
                  'currency': 'S/ ',
                  'total': 100,
                  'items': [],
                  'user': {},
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          )
        : null;
    await tester.pumpWidget(
      JalateApp(state: await server.app(), initialRoute: '/my'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    final cancel = find.widgetWithText(OutlinedButton, 'Cancelar');
    final follow = find.widgetWithText(FilledButton, 'Seguir pedido');
    await tester.ensureVisible(follow);
    expect(tester.getSize(cancel), tester.getSize(follow));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final width in [320.0, 430.0]) {
    testWidgets(
      'Detalle del pedido cancelado se conserva y cabe en $width px',
      (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final server = FixtureServer();
        server.intercept = (request) async =>
            request.url.path.endsWith('/orderDetail')
            ? http.Response(
                jsonEncode({
                  'data': {
                    'id': 99,
                    'st': 2,
                    'status': 'cancelled',
                    'store': 'Taquería El Buen Sabor',
                    'currency': 'S/ ',
                    'total': 100,
                    'payment': 1,
                    'order': {},
                  },
                }),
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              )
            : null;
        await tester.pumpWidget(
          JalateApp(state: await server.app(), initialRoute: '/detail/99'),
        );
        await tester.pumpAndSettle();
        expect(find.text('PEDIDO #99'), findsOneWidget);
        expect(find.text('Cancelado'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Método de pago'), 150);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'Pedido activo muestra mapa de seguimiento en tiempo real y panel deslizable',
    (tester) async {
      final server = FixtureServer();
      server.intercept = (request) async =>
          request.url.path.endsWith('/orderDetail')
          ? http.Response(
              jsonEncode({
                'data': {
                  'id': 21,
                  'st': 4,
                  'status': 'dispatched',
                  'store': 'Pollería DTodo',
                  'currency': 'S/ ',
                  'total': 48.5,
                  'payment': 1,
                  'delivery_otp': '833124',
                  'dboy': 'Carlos Repartidor',
                  'dboy_phone': '987654321',
                  'dboy_vehicle': 'moto',
                  'lat': -12.0650,
                  'lng': -75.2040,
                  'order': {
                    'slat': -12.0645,
                    'slng': -75.2030,
                    'lat': -12.0690,
                    'lng': -75.2090,
                    'address': 'Jr. Ancash 450, Huancayo',
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            )
          : null;
      await tester.pumpWidget(
        JalateApp(state: await server.app(), initialRoute: '/detail/21'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Seguimiento de entrega'), findsOneWidget);
      expect(
        find.text('¡Tu pedido va en camino a tu domicilio!'),
        findsOneWidget,
      );
      expect(find.text('Ver todo el mapa'), findsOneWidget);
      expect(find.byType(GoogleMap), findsOneWidget);
      expect(find.byType(DraggableScrollableSheet), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('CÓDIGO OTP DE ENTREGA'),
        150,
      );
      expect(find.text('CÓDIGO OTP DE ENTREGA'), findsOneWidget);
      expect(find.text('833124'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
