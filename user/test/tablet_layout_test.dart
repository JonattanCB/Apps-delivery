import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() async {
    final fonts = FontLoader('Plus Jakarta Sans');
    for (final weight in [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
    ]) {
      fonts.addFont(
        rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'),
      );
    }
    await fonts.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final size in const [
      Size(600, 960),
      Size(768, 1024),
      Size(1024, 1366),
      Size(1366, 1024),
      Size(500, 700),
    ]) {
      testWidgets('tablet ${platform.name} ${size.width}x${size.height}', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final route in [
          '/login',
          '/signup',
          '/home',
          '/item/8/0',
          '/account',
          '/delete-account',
          '/cart',
          '/my',
          '/checkout',
        ]) {
          final app = await FixtureServer().app(
            authenticated: route != '/login',
          );
          await tester.pumpWidget(
            RepaintBoundary(
              key: const Key('tablet-preview'),
              child: JalateApp(state: app, initialRoute: route),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: route);
          // Exercise the actual form viewport with a tablet software keyboard.
          if (route == '/login') {
            tester.view.viewInsets = FakeViewPadding(bottom: size.height * .35);
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$route con teclado',
            );
            tester.view.viewInsets = FakeViewPadding.zero;
            await tester.pumpAndSettle();
          }
          if (const bool.fromEnvironment('TABLET_PREVIEW') &&
              platform == TargetPlatform.iOS &&
              size.width == 768 &&
              (route == '/home' || route == '/home/0')) {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const Key('tablet-preview')),
            );
            await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 1);
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final dir = Directory('build/tablet-audit')
                ..createSync(recursive: true);
              await File('${dir.path}/user-ipad.png')
                  .writeAsBytes(data!.buffer.asUint8List());
              image.dispose();
            });
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          app.dispose();
        }
      }, variant: TargetPlatformVariant({platform}));
    }
  }
}
