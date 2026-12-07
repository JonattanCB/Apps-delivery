import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:user_app_flutter/app/jalate_app.dart';

import 'fixtures.dart';

void main() {
  testWidgets('Denegar permiso no abre la cámara ni sube una imagen', (
    tester,
  ) async {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    var requested = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'requestPermissions') {
            requested = true;
            return {for (final value in call.arguments as List) value: 0};
          }
          return 0;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final server = FixtureServer();
    await tester.pumpWidget(
      JalateApp(state: await server.app(), initialRoute: '/account'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar foto'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tomar foto'));
    await tester.tap(find.text('Tomar foto'));
    await tester.pumpAndSettle();
    expect(requested, isTrue);
    expect(find.textContaining('No se abrió la cámara'), findsOneWidget);
    expect(
      server.requests.where((r) => r.url.path.contains('updateProfilePhoto')),
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Perfil tiene espacio en 320 px y galería pide confirmación antes de abrir',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = FixtureServer();
      await tester.pumpWidget(
        JalateApp(state: await server.app(), initialRoute: '/account'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar foto'));
      await tester.pumpAndSettle();
      final gallery = find.text('Galería');
      await tester.ensureVisible(gallery);
      await tester.tap(gallery);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Elegir foto de perfil'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(
        server.requests.where((r) => r.url.path.contains('updateProfilePhoto')),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Carrito vacío invitado no pide sesión ni llama al API privado', (
    tester,
  ) async {
    final server = FixtureServer()..quantity = 0;
    await tester.pumpWidget(
      JalateApp(
        state: await server.app(authenticated: false),
        initialRoute: '/cart',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tu carrito está vacío'), findsOneWidget);
    expect(find.textContaining('Inicia sesión'), findsNothing);
    expect(
      server.requests.where((r) => r.url.path.contains('getCart')),
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Visitar tienda invitado no consulta el contador privado', (
    tester,
  ) async {
    final server = FixtureServer()..quantity = 0;
    await tester.pumpWidget(
      JalateApp(
        state: await server.app(authenticated: false),
        initialRoute: '/item/8/0',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Inicia sesión'), findsNothing);
    expect(
      server.requests.where((r) => r.url.path.contains('cartCount')),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Inicio muestra categorías sin esperar pedidos pendientes', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final server = FixtureServer();
    server.intercept = (request) async =>
        request.url.path.endsWith('/runningOrder') ? pending.future : null;
    await tester.pumpWidget(
      JalateApp(state: await server.app(), initialRoute: '/home'),
    );
    await tester.pumpAndSettle();
    expect(find.text('¿Qué se te antoja hoy?'), findsOneWidget);
    expect(pending.isCompleted, isFalse);
    pending.complete(http.Response('{"data":[]}', 200));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
