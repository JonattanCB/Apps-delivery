import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';
import 'package:user_app_flutter/config/system_ui.dart';
import 'package:user_app_flutter/views/widgets/app_widgets.dart';

import 'fixtures.dart';

void main() {
  test('La escala de texto mantiene identidad lógica al cambiar los insets del teclado', () {
    final before = PhoneTextScaler(TextScaler.linear(1.6), 390);
    final keyboard = PhoneTextScaler(TextScaler.linear(1.6), 390);
    expect(before, keyboard);
    expect(before.hashCode, keyboard.hashCode);
    expect(before.scale(16), keyboard.scale(16));
    expect(before, isNot(PhoneTextScaler(TextScaler.linear(1.6), 320)));
  });
  setUpAll(() async {
    final font = FontLoader('Plus Jakarta Sans');
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      font.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$name.ttf'));
    }
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(430, 932),
  ]) {
    for (final route in [
      '/splash',
      '/welcome',
      '/login',
      '/signup',
      '/home',
      '/item/8/0',
    ]) {
      testWidgets(
        '$route cabe en ${size.width.toInt()} px con barras del sistema',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
          tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
          addTearDown(tester.view.reset);
          final state = await FixtureServer().app();
          if (route == '/welcome') {
            await state.storage.remove('jalate_user_onboarding_done');
          }
          await tester.pumpWidget(JalateApp(state: state, initialRoute: route));
          if (route == '/splash') {
            await tester.pump(const Duration(milliseconds: 300));
            expect(find.byKey(const Key('splash-logo')), findsOneWidget);
          } else {
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        },
      );
    }
  }

  testWidgets(
    'La barra superior es verde y la navegación continúa hasta la barra blanca del sistema',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 34);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('system-preview'),
          child: JalateApp(
            state: await FixtureServer().app(),
            initialRoute: '/home',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(appSystemOverlay.statusBarIconBrightness, Brightness.light);
      expect(
        appSystemOverlay.systemNavigationBarIconBrightness,
        Brightness.dark,
      );
      expect(tester.getTopLeft(find.byType(Scaffold).first).dy, 24);
      expect(tester.getBottomLeft(find.byType(GlobalNav)).dy, 810);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('system-preview')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final pixels = rgba!.buffer.asUint8List();
        expect(pixels.sublist(0, 4), [0, 107, 45, 255]);
        final last = ((image.height - 1) * image.width + image.width ~/ 2) * 4;
        expect(pixels.sublist(last, last + 4), [255, 255, 255, 255]);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('build/previews/system_bars.png')
            .writeAsBytes(png!.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final route in ['/welcome', '/login', '/signup', '/home', '/item/8/0']) {
    testWidgets('$route admite letra ampliada y teclado en un móvil pequeño', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.reset);
      final state = await FixtureServer().app();
      if (route == '/home') {
        await state.storage.set(
          'current_add',
          'Avenida Giráldez 123, cerca de la Plaza Constitución, Huancayo, Perú',
        );
      }
      if (route == '/welcome') {
        await state.storage.remove('jalate_user_onboarding_done');
      }
      await tester.pumpWidget(JalateApp(state: state, initialRoute: route));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
