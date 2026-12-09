import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:user_app_flutter/config/system_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';
import 'package:user_app_flutter/models/alert_message.dart';
import 'package:user_app_flutter/views/widgets/app_widgets.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() async {
    final fonts = FontLoader('Plus Jakarta Sans');
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      fonts.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$name.ttf'));
    }
    await fonts.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  test(
    'Las alertas traducen validaciones, acceso, carrito y pagos al español',
    () {
      const cases = {
        'Added Successfully': 'Agregado correctamente.',
        'Updated Successfully': 'Actualizado correctamente.',
        'Out of Stock': 'Agotado actualmente.',
        'Invalid credentials': 'El correo o la contraseña no son correctos.',
        'The email field is required.':
            'El campo correo electrónico es obligatorio.',
        'The email has already been taken.':
            'Este correo electrónico ya está registrado.',
        'The password must be at least 8 characters.':
            'La contraseña debe tener al menos 8 caracteres.',
        'Card declined':
            'La tarjeta fue rechazada. Prueba con otro método de pago.',
        'TimeoutException: Future not completed':
            'La solicitud tardó demasiado. Intenta nuevamente.',
        'Exception: No se pudo guardar la dirección.':
            'No se pudo guardar la dirección.',
        'Agregado correctamente': 'Agregado correctamente',
        'Foto actualizada correctamente.': 'Foto actualizada correctamente.',
        'Sin cobertura': 'Sin cobertura',
      };
      for (final entry in cases.entries) {
        expect(alertMessageEs(entry.key), entry.value, reason: entry.key);
      }
    },
  );
  test('Los errores anidados y desconocidos no muestran inglés ni detalles técnicos', () {
    expect(
      alertMessageEs({
        'error': true,
        'errors': {
          'email': ['The email field is required.'],
        },
      }),
      'El campo correo electrónico es obligatorio.',
    );
    expect(
      alertMessageEs('SocketException: Failed host lookup'),
      'No pudimos conectar con el servidor. Revisa tu conexión.',
    );
    expect(
      alertMessageEs('No delivery available at this location'),
      'No se pudo completar la operación. Intenta nuevamente.',
    );
  });
  testWidgets(
    'Los avisos y las confirmaciones del servidor se muestran en español',
    (tester) async {
      await tester.pumpWidget(
        JalateApp(state: await FixtureServer().app(), initialRoute: '/login'),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).first);
      toast(context, 'Invalid credentials');
      await tester.pump();
      expect(
        find.text('El correo o la contraseña no son correctos.'),
        findsOneWidget,
      );
      final answer = confirm(context, 'Something went wrong', 'Card declined');
      await tester.pumpAndSettle();
      expect(
        find.text('Ocurrió un problema. Intenta nuevamente.'),
        findsOneWidget,
      );
      expect(
        find.text('La tarjeta fue rechazada. Prueba con otro método de pago.'),
        findsOneWidget,
      );
      expect(find.text('Cancelar'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'El aviso de acceso oscurece las barras y las restaura al cerrar o entrar',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 34);
      addTearDown(tester.view.reset);
      final server = FixtureServer()..quantity = 0;
      final state = await server.app(authenticated: false);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('login-prompt-preview'),
          child: JalateApp(state: state, initialRoute: '/item/8/0'),
        ),
      );
      await tester.pumpAndSettle();
      Color bar(String key) =>
          tester.widget<ColoredBox>(find.byKey(Key(key))).color;
      expect(bar('system-navigation-background'), const Color(0xFF0D1112));
      await tester.ensureVisible(find.byIcon(Icons.add));
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(find.text('Inicia sesión para continuar'), findsOneWidget);
      expect(
        bar('system-navigation-background'),
        Color.alphaBlend(appModalScrim, const Color(0xFF0D1112)),
      );
      expect(
        bar('system-status-background'),
        Color.alphaBlend(appModalScrim, canvas),
      );
      expect(
        server.requests.where((r) => r.url.path == '/api/addToCart'),
        isEmpty,
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('login-prompt-preview')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/previews/login_prompt.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(png!.buffer.asUint8List());
        image.dispose();
      });
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(bar('system-navigation-background'), const Color(0xFF0D1112));
      expect(bar('system-status-background'), canvas);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(bar('system-navigation-background'), const Color(0xFF0D1112));
      expect(bar('system-status-background'), canvas);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
