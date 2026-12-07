import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:user_app_flutter/app/jalate_app.dart';

import 'fixtures.dart';

void main() {
  testWidgets(
    'La eliminación requiere confirmación, conserva sesión si falla y limpia datos después de aceptación',
    (tester) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var accepted = false;
      var requests = 0;
      Future<http.Response?> handler(http.Request request) async {
        if (!request.url.path.endsWith('/account-deletion')) {
          return null;
        }
        requests++;
        expect(request.method, 'POST');
        expect(request.headers['Authorization'], startsWith('Bearer '));
        final payload = jsonDecode(request.body) as Map;
        expect(payload['password'], 'MiClaveActual123');
        expect(payload['confirm'], true);
        return http.Response(
          jsonEncode(
            accepted
                ? {
                    'success': true,
                    'status': 'completed',
                    'reference': 'test-reference',
                    'message': 'Cuenta eliminada.',
                  }
                : {'message': 'No se pudo verificar la contraseña.'},
          ),
          accepted ? 200 : 422,
        );
      }

      final fixture = FixtureServer();
      fixture.intercept = handler;
      final app = await fixture.app();
      await app.storage.set('access_token', 'deletion-token');
      await tester.pumpWidget(
        JalateApp(state: app, initialRoute: '/delete-account'),
      );
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Solicitar eliminación');
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'MiClaveActual123');
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(app.storage.authenticated, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      accepted = true;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.textContaining('test-reference'), findsOneWidget);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(app.storage.authenticated, isFalse);
      expect(requests, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
