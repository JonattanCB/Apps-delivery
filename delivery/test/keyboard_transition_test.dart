import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery_flutter_new/app/delivery_app.dart';

import 'package:delivery_flutter_new/config/system_ui.dart';

import 'fixtures.dart';

void main() {
  for (final route in ['/login']) {
    testWidgets(
      '$route mantiene foco y texto durante la apertura del teclado',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final fixture = Fixture();
        final app = await fixture.app();
        await tester.pumpWidget(DeliveryApp(app: app, initialRoute: route));
        await tester.pumpAndSettle();
        final field = find.byType(TextFormField).first;
        await tester.ensureVisible(field);
        await tester.tap(field);
        await tester.pump();
        expect(tester.testTextInput.isVisible, isTrue);
        await tester.enterText(field, 'prueba');
        final requests = fixture.requests.length;
        var systemFrameRebuilds = 0;
        final previousBuildCallback = debugOnRebuildDirtyWidget;
        debugOnRebuildDirtyWidget = (element, builtOnce) {
          if (element.widget is AppSystemFrame) systemFrameRebuilds++;
          previousBuildCallback?.call(element, builtOnce);
        };
        addTearDown(() => debugOnRebuildDirtyWidget = previousBuildCallback);
        for (final bottom in [60.0, 150.0, 280.0, 0.0]) {
          tester.view.viewInsets = FakeViewPadding(bottom: bottom);
          await tester.pump(const Duration(milliseconds: 16));
          final editable = tester.widget<EditableText>(
            find.descendant(of: field, matching: find.byType(EditableText)),
          );
          expect(editable.focusNode.hasFocus, isTrue);
          expect(editable.controller.text, 'prueba');
        }
        expect(fixture.requests.length, requests);
        expect(systemFrameRebuilds, 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        app.dispose();
      },
    );
  }
}
