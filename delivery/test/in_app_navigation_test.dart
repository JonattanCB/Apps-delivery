import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:delivery_flutter_new/app/delivery_app.dart';
import 'package:delivery_flutter_new/controllers/navigation_controller.dart';
import 'package:delivery_flutter_new/controllers/orders_controller.dart';
import 'package:delivery_flutter_new/models/delivery_order.dart';
import 'package:delivery_flutter_new/models/navigation_route.dart';
import 'package:delivery_flutter_new/services/api_service.dart';
import 'package:delivery_flutter_new/services/routes_service.dart';
import 'package:delivery_flutter_new/views/widgets/brand_launch.dart';
import 'package:delivery_flutter_new/views/widgets/delivery_map_layout.dart';
import 'package:delivery_flutter_new/views/widgets/route_map.dart';

import 'fixtures.dart';

const samplePolyline = r'_p~iF~ps|U_ulLnnqC_mqNvxq`@';
Map<String, dynamic> routeResponse() => {
  'routes': [
    {
      'distanceMeters': 1500,
      'duration': '360s',
      'polyline': {'encodedPolyline': samplePolyline},
      'legs': [
        {
          'steps': [
            {
              'navigationInstruction': {'instructions': 'Gira a la derecha'},
              'endLocation': {
                'latLng': {'latitude': 40.7, 'longitude': -120.95},
              },
            },
          ],
        },
      ],
    },
  ],
};

void main() {
  test(
    'Cambiar coordenadas actualiza la ruta y finalizar detiene la navegación',
    () async {
      final f = Fixture();
      final app = await f.app();
      app.config.values['GOOGLE_ROUTES_API_KEY'] = 'fake-key';
      var requests = 0;
      final service = RoutesService(
        app.config,
        client: MockClient((r) async {
          requests++;
          return http.Response(jsonEncode(routeResponse()), 200);
        }),
      );
      final nav = DeliveryNavigationController(app, routes: service);
      nav.position = const NavigationPoint(-12.06, -75.20);
      final first = {...f.order, 'slat': -12.07, 'slng': -75.21};
      nav.updateOrder(DeliveryOrder(first));
      nav.start();
      await Future<void>.delayed(Duration.zero);
      expect(requests, 1);
      nav.updateOrder(DeliveryOrder({...first, 'slat': -12.08}));
      await Future<void>.delayed(Duration.zero);
      expect(requests, 2);
      nav.updateOrder(DeliveryOrder({...first, 'st': 5}));
      expect(nav.active, false);
      expect(nav.route, isNull);
      nav.dispose();
      app.dispose();
    },
  );
  test('Servicio deshabilitado explica por qué no aparece la línea', () async {
    final app = await Fixture().app();
    app.config.values['GOOGLE_ROUTES_API_KEY'] = 'fake-key';
    final service = RoutesService(
      app.config,
      client: MockClient(
        (r) async => http.Response(
          jsonEncode({
            'error': {
              'details': [
                {'reason': 'SERVICE_DISABLED'},
              ],
            },
          }),
          403,
        ),
      ),
    );
    await expectLater(
      service.compute(
        const NavigationPoint(-12.06, -75.20),
        const NavigationPoint(-12.07, -75.21),
        bicycle: false,
      ),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'mensaje',
          contains('no está habilitado'),
        ),
      ),
    );
    service.dispose();
    app.dispose();
  });

  test('Google Routes devuelve geometría vial e indicaciones en español para bicicleta', () async {
    final app = await Fixture().app();
    app.config.values['GOOGLE_ROUTES_API_KEY'] = 'fake-routing-key';
    http.Request? captured;
    final service = RoutesService(
      app.config,
      client: MockClient((request) async {
        captured = request;
        return http.Response(jsonEncode(routeResponse()), 200);
      }),
    );
    final route = await service.compute(
      const NavigationPoint(38.5, -120.2),
      const NavigationPoint(43.252, -126.453),
      bicycle: true,
    );
    expect(route.points.length, 3);
    expect(route.points[1], const NavigationPoint(40.7, -120.95));
    expect(route.steps.first.instruction, 'Gira a la derecha');
    expect(route.distanceLabel, '1.5 km');
    expect(route.durationLabel, '6 min');
    final body = jsonDecode(captured!.body) as Map;
    expect(body['travelMode'], 'BICYCLE');
    expect(body['languageCode'], 'es');
    expect(captured!.url.host, 'routes.googleapis.com');
    expect(captured!.headers['X-Goog-Api-Key'], 'fake-routing-key');
    service.dispose();
    app.dispose();
  });

  test(
    'API deshabilitada no inventa una ruta ni expone datos técnicos',
    () async {
      final app = await Fixture().app();
      app.config.values['GOOGLE_ROUTES_API_KEY'] = 'fake-key';
      final service = RoutesService(
        app.config,
        client: MockClient(
          (_) async =>
              http.Response('{"error":{"status":"PERMISSION_DENIED"}}', 403),
        ),
      );
      await expectLater(
        service.compute(
          const NavigationPoint(-12, -75),
          const NavigationPoint(-12.1, -75.1),
          bicycle: false,
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'mensaje',
            'No se pudo calcular el recorrido. Intenta nuevamente más tarde.',
          ),
        ),
      );
      expect(() => NavigationRoute.decodePolyline('?'), throwsFormatException);
      service.dispose();
      app.dispose();
    },
  );

  test(
    'Cerrar navegación no la reinicia con cada actualización del pedido',
    () async {
      final f = Fixture();
      final app = await f.app();
      app.config.values['GOOGLE_ROUTES_API_KEY'] = 'fake-key';
      await app.session.set('current_lat', 38.5);
      await app.session.set('current_lng', -120.2);
      var calls = 0;
      final service = RoutesService(
        app.config,
        client: MockClient((_) async {
          calls++;
          return http.Response(jsonEncode(routeResponse()), 200);
        }),
      );
      final nav = DeliveryNavigationController(app, routes: service);
      final order = DeliveryOrder({...f.order, 'slat': 40.7, 'slng': -120.95});
      nav.updateOrder(order, autoStart: true);
      await Future<void>.delayed(Duration.zero);
      expect(nav.active, isTrue);
      expect(nav.route, isNotNull);
      expect(calls, 1);
      nav.stop();
      nav.updateOrder(order, autoStart: true);
      await Future<void>.delayed(Duration.zero);
      expect(nav.active, isFalse);
      expect(calls, 1);
      nav.dispose();
      app.dispose();
    },
  );

  test('Aceptar con respuesta parcial confirma por detalle sin repetir la aceptación', () async {
    final f = Fixture()..status = 1;
    final app = await f.app();
    final orders = OrdersController(app);
    await orders.load(home: true);
    await app.setOnline(true);
    f.intercept = (request) async {
      if (request.url.path.endsWith('/accept')) {
        f.status = 3;
        return http.Response('{"data":true}', 200);
      }
      return null;
    };
    final assigned = await orders.accept(orders.orders!.first);
    expect(assigned.status, 3);
    expect(f.requests.where((r) => r.url.path.endsWith('/accept')).length, 1);
    expect(
      f.requests.where((r) => r.url.path.endsWith('/orderDetail')).length,
      1,
    );
    expect(orders.orders!.first.status, 3);
    orders.dispose();
    app.dispose();
  });

  test('Un fallo después de asignar se recupera leyendo el pedido, sin una segunda aceptación', () async {
    final f = Fixture()..status = 1;
    final app = await f.app();
    final orders = OrdersController(app);
    await orders.load(home: true);
    await app.setOnline(true);
    f.intercept = (request) async {
      if (request.url.path.endsWith('/accept')) {
        f.status = 3;
        return http.Response('{"message":"Error"}', 500);
      }
      return null;
    };
    expect((await orders.accept(orders.orders!.first)).status, 3);
    expect(f.requests.where((r) => r.url.path.endsWith('/accept')).length, 1);
    orders.dispose();
    app.dispose();
  });

  testWidgets(
    'El panel se expande y se reduce conservando el mapa y la navegación interna',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await Fixture().app();
      await tester.pumpWidget(
        DeliveryApp(app: app, initialRoute: '/order-detail/21'),
      );
      await tester.pumpAndSettle();
      final panel = tester.widget<DraggableScrollableSheet>(
        find.byKey(const Key('delivery-information-sheet')),
      );
      expect(panel.controller!.size, closeTo(.28, .01));
      final map = tester.state(find.byType(RouteMap));
      await tester.drag(
        find.byKey(const Key('delivery-sheet-handle')),
        const Offset(0, -260),
      );
      await tester.pumpAndSettle();
      expect(panel.controller!.size, greaterThan(.5));
      expect(tester.state(find.byType(RouteMap)), same(map));
      await tester.drag(
        find.byKey(const Key('delivery-sheet-handle')),
        const Offset(0, 500),
      );
      await tester.pumpAndSettle();
      expect(panel.controller!.size, closeTo(.18, .01));
      final nav = tester
          .widget<DeliveryNavigationScope>(find.byType(DeliveryNavigationScope))
          .navigation;
      final expansion = panel.controller!.animateTo(
        .55,
        duration: const Duration(milliseconds: 100),
        curve: Curves.linear,
      );
      await tester.pumpAndSettle();
      await expansion;
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Navegar'));
      await tester.tap(find.widgetWithText(FilledButton, 'Navegar'));
      await tester.pumpAndSettle();
      expect(nav.active, isTrue);
      expect(find.byType(RouteMap), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'El modo horizontal organiza el mapa y la entrega en dos columnas sin desbordamiento',
    (tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await Fixture().app();
      await tester.pumpWidget(
        DeliveryApp(app: app, initialRoute: '/order-detail/21'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RouteMap), findsOneWidget);
      expect(find.text('Datos de la entrega'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Navegar'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'El modo horizontal permite ver el mapa a pantalla completa y volver a los detalles',
    (tester) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await Fixture().app();
      await tester.pumpWidget(
        DeliveryApp(app: app, initialRoute: '/order-detail/21'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RouteMap), findsOneWidget);
      expect(find.text('Ver todo el mapa'), findsOneWidget);

      await tester.tap(find.text('Ver todo el mapa'));
      await tester.pumpAndSettle();
      expect(find.text('Ver detalles'), findsWidgets);
      expect(find.text('Datos de la entrega'), findsNothing);

      await tester.tap(find.text('Ver detalles').first);
      await tester.pumpAndSettle();
      expect(find.text('Datos de la entrega'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'El arranque de producción abre login directamente después de la carga nativa',
    (tester) async {
      final app = await Fixture().app(authenticated: false);
      await tester.pumpWidget(DeliveryApp(app: app, startupPrepared: true));
      await tester.pumpAndSettle();
      expect(find.byType(BrandLaunch), findsNothing);
      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(find.textContaining('Hola,'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Una sesión inválida pasa de carga a login sin mostrar Inicio ni otra transición',
    (tester) async {
      final pending = Completer<http.Response>();
      final f = Fixture();
      f.intercept = (request) async {
        if (request.url.path.endsWith('/setStatus')) {
          return http.Response('{"message":"Unauthenticated"}', 401);
        }
        if (request.url.path.endsWith('/getLang')) return pending.future;
        return null;
      };
      final app = await f.app();
      await tester.pumpWidget(DeliveryApp(app: app));
      await tester.pumpAndSettle();
      expect(find.byType(BrandLaunch), findsOneWidget);
      expect(find.textContaining('Hola,'), findsNothing);
      pending.complete(http.Response('{"setting":{},"text":{}}', 200));
      await tester.pumpAndSettle();
      expect(find.byType(BrandLaunch), findsNothing);
      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(
        ModalRoute.of(tester.element(find.text('Iniciar sesión')))
            ?.transitionDuration,
        Duration.zero,
      );
      expect(find.textContaining('Hola,'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
