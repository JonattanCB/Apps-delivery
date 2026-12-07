import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:user_app_flutter/services/api_service.dart';
import 'package:user_app_flutter/controllers/app_controller.dart';
import 'package:user_app_flutter/config/app_config.dart';
import 'package:user_app_flutter/services/storage_service.dart';
import 'package:user_app_flutter/main.dart';

import 'fixtures.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Plus Jakarta Sans');
    for (final name in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$name.ttf'));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  testWidgets(
    'El acceso conserva las acciones de usuario y valida datos vacíos',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'setting': '{"verify_type":0}',
        'app_text': '{}',
        'lid': '0',
      });
      final config = AppConfig({'API_URL': 'https://example.test/api/'});
      final storage = AppStorage(await SharedPreferences.getInstance());
      final app = AppController(
        config,
        storage,
        Api(
          config,
          storage,
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
      );
      await tester.pumpWidget(JalateApp(state: app, initialRoute: '/login'));
      await tester.pumpAndSettle();
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('login-form-card'))).dy,
        greaterThanOrEqualTo(336),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('login-brand-logo'))).dy,
        greaterThanOrEqualTo(88),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('login-brand-group'))).dy,
        greaterThanOrEqualTo(56),
      );
      expect(find.text('Regístrate'), findsOneWidget);
      await tester.ensureVisible(find.text('Entrar'));
      await tester.tap(find.text('Entrar'));
      await tester.pump();
      expect(find.text('Completa este campo'), findsNWidgets(2));
      expect(find.byType(TextFormField), findsNWidgets(2));
    },
  );
  testWidgets(
    'El primer toque pide el teclado sin esperas y Siguiente pasa a contraseña',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = FixtureServer()..quantity = 0;
      final app = await server.app(authenticated: false);
      await tester.pumpWidget(JalateApp(state: app, initialRoute: '/login'));
      await tester.pumpAndSettle();
      final email = find.byType(TextFormField).at(0);
      await tester.ensureVisible(email);
      tester.testTextInput.log.clear();
      await tester.tap(email);
      await tester.pump();
      expect(tester.testTextInput.hasAnyClients, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(
        tester.testTextInput.log.any((call) => call.method == 'TextInput.show'),
        isTrue,
      );
      await tester.enterText(email, 'maria@example.test');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      final password = find.byType(TextFormField).at(1);
      expect(
        tester
            .widget<TextField>(
              find.descendant(of: password, matching: find.byType(TextField)),
            )
            .focusNode!
            .hasFocus,
        isTrue,
      );
      expect(tester.testTextInput.isVisible, isTrue);
      // Keyboard insets must preserve the focused client and entered text.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      expect(
        tester
            .widget<TextField>(
              find.descendant(of: password, matching: find.byType(TextField)),
            )
            .focusNode!
            .hasFocus,
        isTrue,
      );
      expect(
        tester.widget<TextFormField>(email).controller!.text,
        'maria@example.test',
      );
      await tester.enterText(password, 'password-test');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(app.storage.authenticated, isTrue);
      expect(
        server.requests.where((r) => r.url.path == '/api/login').length,
        1,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
