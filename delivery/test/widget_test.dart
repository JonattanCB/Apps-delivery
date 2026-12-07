import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery_flutter_new/app/delivery_app.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() async {
    if (const bool.fromEnvironment('PREVIEW')) {
      final loader = FontLoader('Plus Jakarta Sans');
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        loader.addFont(
          rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'),
        );
      }
      await loader.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    }
  });
  for (final width in [320.0, 430.0]) {
    for (final route in [
      '/login',
      '/home/0',
      '/my',
      '/detail/21',
      '/order-detail/21',
      '/earn',
      '/account',
      '/setting',
      '/changepass',
      '/contact',
      '/delivery',
      '/legal/privacy',
      '/legal/terms',
      '/legal/cookies',
    ]) {
      testWidgets('$route cabe en $width px con texto ampliado', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        if (route.startsWith('/legal/')) {
          await tester.runAsync(
            () => rootBundle.loadString(
              'assets/legal/${Uri.parse(route).pathSegments.last}.txt',
            ),
          );
        }
        final app = await Fixture().app(authenticated: route != '/login');
        await tester.pumpWidget(
          RepaintBoundary(
            key: const Key('preview'),
            child: DeliveryApp(app: app, initialRoute: route),
          ),
        );
        if (route.startsWith('/legal/')) {
          await tester.runAsync(
            () => rootBundle.loadString(
              'assets/legal/${Uri.parse(route).pathSegments.last}.txt',
            ),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (const bool.fromEnvironment('PREVIEW') &&
            width == 430 &&
            (!route.startsWith('/legal/') ||
                const bool.fromEnvironment('PREVIEW_LEGAL'))) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const Key('preview')),
          );
          await tester.runAsync(() async {
            final bitmap = await boundary.toImage(pixelRatio: 1);
            final bytes = await bitmap.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final path =
                '/tmp/delivery-previews/${route.replaceAll('/', '_')}.png';
            await Directory('/tmp/delivery-previews').create(recursive: true);
            await File(path).writeAsBytes(bytes!.buffer.asUint8List());
            bitmap.dispose();
          });
          if (route == '/detail/21') {
            final panel = tester.widget<DraggableScrollableSheet>(
              find.byType(DraggableScrollableSheet),
            );
            final expansion = panel.controller!.animateTo(
              .92,
              duration: const Duration(milliseconds: 100),
              curve: Curves.linear,
            );
            await tester.pumpAndSettle();
            await expansion;
            await tester.runAsync(() async {
              final bitmap = await boundary.toImage(pixelRatio: 1);
              final bytes = await bitmap.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File('/tmp/delivery-previews/detail_panel_expanded.png')
                  .writeAsBytes(bytes!.buffer.asUint8List());
              bitmap.dispose();
            });
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
        app.dispose();
      });
    }
  }
  testWidgets('La ruta privada sin sesión muestra acceso', (tester) async {
    final app = await Fixture().app(authenticated: false);
    await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/my'));
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  for (final size in const [Size(844, 390), Size(740, 360)]) {
    for (final route in const [
      '/login',
      '/home/0',
      '/my',
      '/detail/21',
      '/order-detail/21',
      '/earn',
      '/account',
    ]) {
      testWidgets(
        '$route cabe en horizontal ${size.width}x${size.height} sin desbordamiento',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final app = await Fixture().app();
          await tester.pumpWidget(DeliveryApp(app: app, initialRoute: route));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          app.dispose();
        },
      );
    }
  }
}
