import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/app/store_app.dart';
import 'package:store/views/widgets/ui.dart';

import 'fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Plus Jakarta Sans');
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$name.ttf'));
    }
    await loader.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    await (FontLoader('packages/cupertino_icons/CupertinoIcons')..addFont(
          rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf'),
        ))
        .load();
  });
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final width in [320.0, 430.0]) {
      testWidgets(
        'mobile screens remain usable on ${platform.name} at $width px',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.2;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          for (final route in [
            '/home',
            '/my',
            '/item',
            '/account',
            '/detail/102',
            '/product/10',
            '/category',
            '/schedule',
            '/plan',
            '/setting',
            '/shipping',
            '/addons/10',
            '/dboy/102',
            '/contact',
          ]) {
            final f = await Fixture.create();
            final boundary = GlobalKey();
            await tester.pumpWidget(
              RepaintBoundary(
                key: boundary,
                child: StoreApp(
                  key: UniqueKey(),
                  app: f.app,
                  initialRoute: route,
                  loadLocale: false,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$route ${platform.name} $width',
            );
            if (const bool.fromEnvironment('PREVIEW') &&
                [
                  '/home',
                  '/item',
                  '/detail/102',
                  '/product/10',
                  '/account',
                  '/schedule',
                  '/plan',
                ].contains(route)) {
              await tester.runAsync(() async {
                final image =
                    await (boundary.currentContext!.findRenderObject()!
                            as RenderRepaintBoundary)
                        .toImage(pixelRatio: 1);
                final data = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final name = route.replaceAll('/', '-');
                final dir = Directory('.impeccable/review/screenshots')
                  ..createSync(recursive: true);
                File('${dir.path}/${platform.name}-${width.toInt()}$name.png')
                    .writeAsBytesSync(data!.buffer.asUint8List());
                image.dispose();
              });
            }
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            f.app.dispose();
          }
        },
        variant: TargetPlatformVariant({platform}),
      );
    }
  }
  testWidgets(
    'login, signup and recovery are accessible without an authenticated session',
    (tester) async {
      for (final route in ['/login', '/signup', '/changepass']) {
        final f = await Fixture.create(authenticated: false);
        await tester.pumpWidget(
          StoreApp(
            key: UniqueKey(),
            app: f.app,
            initialRoute: route,
            loadLocale: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(TextFormField), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        f.app.dispose();
      }
    },
  );
  testWidgets('protected routes cannot show store data after logout', (
    tester,
  ) async {
    final f = await Fixture.create();
    await tester.pumpWidget(
      StoreApp(app: f.app, initialRoute: '/home', loadLocale: false),
    );
    await tester.pumpAndSettle();
    expect(find.text('La Esquina'), findsOneWidget);
    await f.app.logout();
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('La Esquina'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    f.app.dispose();
  });
  testWidgets('store shows the pickup OTP instead of asking to enter it', (
    tester,
  ) async {
    final f = await Fixture.create();
    await tester.pumpWidget(
      StoreApp(app: f.app, initialRoute: '/detail/102', loadLocale: false),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('654321'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('654321'), findsOneWidget);
    expect(find.text('Validar código'), findsNothing);
    expect(find.textContaining('Él debe ingresarlo en su app'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    f.app.dispose();
  });
  testWidgets('inactive products are visible and can be turned on', (
    tester,
  ) async {
    final f = await Fixture.create();
    await tester.pumpWidget(
      StoreApp(app: f.app, initialRoute: '/item', loadLocale: false),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jugo de fruta'), findsOneWidget);
    final switches = find.byType(Switch);
    expect(switches, findsNWidgets(2));
    await tester.tap(switches.last);
    await tester.pumpAndSettle();
    expect(
      f.requests.any(
        (r) =>
            r.url.path.endsWith('changeStatus') &&
            r.url.queryParameters['id'] == '11' &&
            r.url.queryParameters['status'] == '0',
      ),
      true,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    f.app.dispose();
  });
  testWidgets('active order status filter stays scoped to active orders', (
    tester,
  ) async {
    final f = await Fixture.create();
    await tester.pumpWidget(
      StoreApp(app: f.app, initialRoute: '/my', loadLocale: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Todos los estados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('En revisión').last);
    await tester.pumpAndSettle();
    expect(find.text('Pedido #101'), findsNothing);
    expect(find.text('Sin pedidos en esta sección'), findsOneWidget);
    await tester.tap(find.text('Completados'));
    await tester.pumpAndSettle();
    expect(find.text('Pedido #90'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    f.app.dispose();
  });
  testWidgets('detail shows the extended price for a multi-unit order line', (
    tester,
  ) async {
    final f = await Fixture.create();
    await tester.pumpWidget(
      StoreApp(app: f.app, initialRoute: '/detail/101', loadLocale: false),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('S/ 37.00'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cantidad: 2 · Personal'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    f.app.dispose();
  });
  testWidgets('store navigation switches sections without stacking tabs', (
    tester,
  ) async {
    final f = await Fixture.create();
    await tester.pumpWidget(
      StoreApp(app: f.app, initialRoute: '/home', loadLocale: false),
    );
    await tester.pumpAndSettle();
    for (final entry in [
      (2, 'Productos'),
      (1, 'Pedidos'),
      (3, 'Cuenta'),
      (0, 'Inicio'),
    ]) {
      await tester.tap(
        find.descendant(
          of: find.byType(StoreNavigation),
          matching: find.text(entry.$2),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<StoreNavigation>(find.byType(StoreNavigation))
            .selectedIndex,
        entry.$1,
      );
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    f.app.dispose();
  });
}
