import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';

import '../test/fixtures.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('Tiempo de teclado real en acceso, registro y búsqueda de tienda', (
    tester,
  ) async {
    final samples = <Map<String, dynamic>>[];
    // FixtureServer uses an in-memory preferences store and a mock HTTP client.
    // This test does not alter saved user preferences or contact the backend.
    for (final route in ['/login', '/signup', '/item/8/0']) {
      final state = await (FixtureServer()..quantity = 0).app(
        authenticated: false,
      );
      await tester.pumpWidget(
        JalateApp(key: ValueKey(route), state: state, initialRoute: route),
      );
      await tester.pumpAndSettle();
      final field = find.byType(TextFormField).first;
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      final stopwatch = Stopwatch()..start();
      await tester.tap(field);
      while (tester.view.viewInsets.bottom == 0 &&
          stopwatch.elapsedMilliseconds < 5000) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final insetMs = stopwatch.elapsedMilliseconds;
      expect(tester.view.viewInsets.bottom, greaterThan(0), reason: route);
      await tester.pumpAndSettle();
      samples.add({'route': route, 'first_ime_inset_ms': insetMs});
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    }
    binding.reportData = {'keyboard_samples': samples};
    // A stable marker allows the development CLI to retain results in its log.
    // No text is entered into any field and no login/order is submitted.
    // ignore: avoid_print
    print('KEYBOARD_PROFILE_RESULT=${jsonEncode(samples)}');
  });
}
