import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';

import 'fixtures.dart';

void main() {
  for (final width in [320.0, 430.0]) {
    testWidgets(
      'Información de tienda organizada en $width px con texto ampliado',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final server = FixtureServer();
        final app = await server.app();
        await app.storage.setJson('store_data', {
          ...server.store,
          'open': false,
          'name': 'Restaurante Sabores de Huancayo',
          'address': 'Avenida de los Restaurantes 123, Huancayo, Junín, Perú',
        });
        await tester.pumpWidget(JalateApp(state: app, initialRoute: '/info'));
        await tester.pumpAndSettle();
        expect(find.text('Cerrada ahora'), findsOneWidget);
        expect(find.text('Llamar'), findsOneWidget);
        expect(find.text('Cómo llegar'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Horario de atención'), 180);
        await tester.pumpAndSettle();
        expect(find.text('09:00 – 22:00'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
