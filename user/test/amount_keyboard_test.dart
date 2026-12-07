import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';
import 'package:user_app_flutter/models/json.dart';

import 'fixtures.dart';

void main() {
  test('Los montos del teclado español conservan sus decimales', () {
    expect(inputAmount('120,50'), 120.5);
    expect(inputAmount('1.200,50'), 1200.5);
    expect(inputAmount('1,200.50'), 1200.5);
    expect(inputAmount('Infinity'), 0);
    expect(inputAmount('NaN'), 0);
  });
  testWidgets(
    'La propina abre teclado al primer toque y devuelve los decimales con coma',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await FixtureServer().app(authenticated: false);
      await tester.pumpWidget(JalateApp(state: app, initialRoute: '/login'));
      await tester.pumpAndSettle();
      final navigator = Navigator.of(
        tester.element(find.byType(Scaffold).first),
      );
      final result = navigator.pushNamed('/tip');
      await tester.pumpAndSettle();
      final field = find.widgetWithText(TextFormField, 'Otro monto');
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(field, '120,50');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      final editable = tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      expect(editable.focusNode.hasFocus, isTrue);
      expect(editable.controller.text, '120,50');
      expect(editable.enableSuggestions, isFalse);
      await tester.ensureVisible(find.text('Aplicar propina'));
      await tester.tap(find.text('Aplicar propina'));
      await tester.pumpAndSettle();
      expect(await result, 120.5);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
