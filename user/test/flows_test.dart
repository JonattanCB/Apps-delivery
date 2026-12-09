import 'package:user_app_flutter/app/app_scope.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/controllers/app_controller.dart';
import 'package:user_app_flutter/views/catalog/catalog.dart';
import 'package:user_app_flutter/main.dart';

import 'fixtures.dart';

Future<void> mount(WidgetTester tester, AppController app, String route) async {
  if (route == '/welcome') {
    await app.storage.remove('jalate_user_onboarding_done');
  }
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('preview'),
      child: JalateApp(state: app, initialRoute: route),
    ),
  );
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(JalateApp));
  await tester.runAsync(() async {
    for (final asset in [
      'assets/bg.jpg',
      'assets/b.jpeg',
      'assets/res.png',
      'assets/gro.png',
      'assets/brand/altoke-logo.png',
      'assets/brand/altoke-hero.jpg',
    ]) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> preview(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('preview')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/previews/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Plus Jakarta Sans');
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$name.ttf'));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  for (final route in [
    '/welcome',
    '/login',
    '/signup',
    '/forgot',
    '/home',
    '/promos',
    '/item/8/0',
    '/cart',
    '/checkout',
    '/account',
    '/setting',
    '/my?type=history',
    '/done',
    '/faq',
    '/about',
    '/contact',
    '/detail/99',
    '/rate/21',
  ]) {
    testWidgets(
      'Pantalla $route se renderiza a 390 × 844 sin errores de layout',
      (tester) async {
        final server = FixtureServer();
        await mount(tester, await server.app(), route);
        expect(tester.takeException(), isNull);
        await preview(tester, route.replaceAll(RegExp(r'[^a-z0-9]'), '_'));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  testWidgets(
    'Agregar un producto actualiza el carrito y conserva el control de cantidad',
    (tester) async {
      final server = FixtureServer()..quantity = 0;
      final app = await server.app();
      await mount(tester, app, '/item/8/0');
      await tester.ensureVisible(find.byIcon(Icons.add));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(server.quantity, 1);
      expect(app.cartCount, 1);
      expect(
        server.requests.where((r) => r.url.path == '/api/addToCart').length,
        1,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Confirmar una variante agrega el producto al volver a la tienda',
    (tester) async {
      final server = FixtureServer()
        ..quantity = 0
        ..withOptions = true;
      final app = await server.app();
      await mount(tester, app, '/item/8/0');
      await tester.ensureVisible(find.byIcon(Icons.add));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      final add = find.textContaining('Agregar al carrito');
      expect(add, findsOneWidget);
      await preview(tester, 'product_options_compact');
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(server.quantity, 1);
      expect(app.cartCount, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Checkout de recogida envía los mismos campos y abre el pedido creado',
    (tester) async {
      final server = FixtureServer();
      await mount(tester, await server.app(), '/checkout');
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recoger en tienda').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hoy mismo').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Método de Pago'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Efectivo contra entrega'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ordenar ahora'));
      await tester.tap(find.text('Ordenar ahora'));
      await tester.pumpAndSettle();
      expect(
        server.requests.where((r) => r.url.path == '/api/order').length,
        1,
      );
      expect(find.text('Detalle del pedido'), findsOneWidget);
      expect(find.text('Pedido confirmado'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'Extras obligatorios y variantes bloquean o habilitan Agregar al carrito',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final server = FixtureServer();
      final app = await server.app();
      final item = {
        ...server.product,
        's_price': 80,
        'm_price': 100,
        'addon': [
          {
            'id': 1,
            'name': 'Salsa',
            'type': 1,
            'req': 1,
            'item': [
              {'id': 1, 'name': 'Roja', 'price': 0},
              {'id': 2, 'name': 'Verde', 'price': 0},
            ],
          },
        ],
      };
      await tester.pumpWidget(
        AppScope(
          state: app,
          child: MaterialApp(home: ProductOptionsPage(item: item)),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byType(FilledButton);
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.ensureVisible(find.text('Roja'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Roja'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
