import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery_flutter_new/app/delivery_app.dart';
import 'package:delivery_flutter_new/config/system_ui.dart';

import 'fixtures.dart';

void main() {
  testWidgets(
    'Las alertas globales y anidadas cubren las barras al cambiar de pantalla',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 34);
      addTearDown(tester.view.reset);
      final app = await Fixture().app(authenticated: false);
      await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/login'));
      await tester.pumpAndSettle();
      Color bar(String key) =>
          tester.widget<ColoredBox>(find.byKey(Key(key))).color;
      final dimmed = Color.alphaBlend(appModalScrim, const Color(0xFF0D1112));
      final navigator = Navigator.of(
        tester.element(find.byType(Scaffold).first),
      );
      // These calls deliberately bypass the app's confirm/sheet helpers.
      for (var page = 0; page < 2; page++) {
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) =>
                Scaffold(body: Center(child: Text('Pantalla $page'))),
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(Scaffold).last);
        final dialog = showDialog<void>(
          context: context,
          barrierColor: appModalScrim,
          builder: (_) => const AlertDialog(title: Text('Alerta')),
        );
        await tester.pumpAndSettle();
        expect(bar('system-navigation-background'), dimmed);
        expect(
          bar('system-status-background'),
          Color.alphaBlend(appModalScrim, const Color(0xFF0D1112)),
        );
        final overlay = tester
            .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
              find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            )
            .first
            .value;
        expect(overlay.systemNavigationBarColor, dimmed);
        final nested = showModalBottomSheet<void>(
          context: context,
          barrierColor: appModalScrim,
          builder: (_) => const SizedBox(height: 120, child: Text('Opciones')),
        );
        await tester.pumpAndSettle();
        navigator.pop();
        await tester.pumpAndSettle();
        await nested;
        expect(bar('system-navigation-background'), dimmed);
        navigator.pop();
        await tester.pump();
        expect(bar('system-navigation-background'), dimmed);
        await tester.pumpAndSettle();
        await dialog;
        expect(bar('system-navigation-background'), const Color(0xFF0D1112));
        navigator.pop();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
