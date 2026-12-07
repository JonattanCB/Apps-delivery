import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';

import 'fixtures.dart';

import 'package:user_app_flutter/views/widgets/app_widgets.dart';

void main() {
  for (final reference in ['', '  A1234  ']) {
    testWidgets('Registro envía referencia opcional limpia: "$reference"', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = FixtureServer();
      await tester.pumpWidget(
        JalateApp(
          state: await server.app(authenticated: false),
          initialRoute: '/signup',
        ),
      );
      await tester.pumpAndSettle();
      Future<void> fill(String label, String value) async {
        final field = find.descendant(
          of: find.byWidgetPredicate((w) => w is AppField && w.label == label),
          matching: find.byType(TextFormField),
        );
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }

      await fill('Nombre completo', 'Usuario de prueba');
      await fill('Teléfono', '987654321');
      await fill('Correo electrónico', 'prueba@example.test');
      await fill('Código de referencia (opcional)', reference);
      await fill('Contraseña', 'ClavePrueba123');
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pump();
      expect(tester.widget<Checkbox>(checkbox).value, isTrue);
      final button = find.text('Registrarse');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final request = server.requests.singleWhere(
        (r) => r.url.path == '/api/signup',
      );
      final payload = jsonDecode(request.body) as Map;
      if (reference.isEmpty) {
        expect(payload.containsKey('rcode'), isFalse);
      } else {
        expect(payload['rcode'], 'A1234');
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
