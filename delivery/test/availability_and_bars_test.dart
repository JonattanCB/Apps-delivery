import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:delivery_flutter_new/app/delivery_app.dart';
import 'package:delivery_flutter_new/config/system_ui.dart';
import 'package:delivery_flutter_new/views/widgets/ui.dart';

import 'fixtures.dart';

void main() {
  test(
    'El login desconecta en servidor aunque la sesión anterior siga conectada',
    () async {
      final f = Fixture();
      f.intercept = (r) async => r.url.path.endsWith('/login')
          ? http.Response(
              jsonEncode({
                'access_token': 'new-token',
                'user': {...f.user, 'online': 1},
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            )
          : null;
      final app = await f.app(authenticated: false);
      await app.login('maria@example.test', 'password');
      expect(app.online, isFalse);
      final status = f.requests.singleWhere(
        (r) => r.url.path.endsWith('/setStatus'),
      );
      expect(status.headers['Authorization'], 'Bearer new-token');
      expect(status.url.queryParameters['online'], '0');
      expect(
        f.requests.where((r) => r.url.path.contains('updateLocation')),
        isEmpty,
      );
      await app.cache({
        'dboy': {...f.user, 'online': 1},
      });
      expect(app.online, isFalse);
      await app.setOnline(true);
      expect(app.online, isTrue);
      await app.setOnline(false);
      expect(app.online, isFalse);
      app.dispose();
    },
  );

  testWidgets(
    'Alertas y hojas oscurecen ambas barras hasta terminar de cerrar',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 34);
      addTearDown(tester.view.reset);
      final app = await Fixture().app(authenticated: false);
      await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/login'));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(Scaffold).first);
      Color bar(String key) =>
          tester.widget<ColoredBox>(find.byKey(Key(key))).color;
      expect(bar('system-status-background'), primary);
      expect(bar('system-navigation-background'), const Color(0xFFF3F7F2));
      final answer = confirm(context, 'Confirmar', '¿Continuar?');
      await tester.pumpAndSettle();
      expect(
        bar('system-status-background'),
        Color.alphaBlend(appModalScrim, primary),
      );
      expect(
        bar('system-navigation-background'),
        Color.alphaBlend(appModalScrim, const Color(0xFFF3F7F2)),
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      expect(
        bar('system-navigation-background'),
        Color.alphaBlend(appModalScrim, const Color(0xFFF3F7F2)),
      );
      await tester.pumpAndSettle();
      expect(await answer, isFalse);
      expect(bar('system-navigation-background'), const Color(0xFFF3F7F2));
      final sheet = appBottomSheet<void>(
        context,
        builder: (context) => TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar hoja'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        bar('system-navigation-background'),
        Color.alphaBlend(appModalScrim, const Color(0xFFF3F7F2)),
      );
      await tester.tap(find.text('Cerrar hoja'));
      await tester.pumpAndSettle();
      await sheet;
      expect(bar('system-status-background'), primary);
      expect(bar('system-navigation-background'), const Color(0xFFF3F7F2));
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
