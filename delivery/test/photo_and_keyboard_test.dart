import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:delivery_flutter_new/app/delivery_app.dart';
import 'package:delivery_flutter_new/config/system_ui.dart';
import 'package:delivery_flutter_new/controllers/account_controller.dart';
import 'package:delivery_flutter_new/services/api_service.dart';

import 'fixtures.dart';

void main() {
  test('La foto tiene vista previa inmediata y reemplaza la URL anterior sin recargar el perfil', () async {
    final fixture = Fixture();
    final app = await fixture.app();
    await app.session.saveUser({
      ...app.user,
      'profile_img_url': 'https://example.test/old.jpg',
    });
    final controller = AccountController(app);
    final pending = Completer<http.Response>();
    fixture.intercept = (r) async =>
        r.url.path.endsWith('/updateProfilePhoto') ? pending.future : null;
    final upload = controller.photo([1, 2, 3], 'new.jpg');
    expect(controller.photoPreview, orderedEquals([1, 2, 3]));
    pending.complete(
      http.Response(
        jsonEncode({
          'file_name': 'new.jpg',
          'image_url': 'https://example.test/new.jpg',
        }),
        200,
      ),
    );
    await upload;
    expect(
      app.user['profile_img_url'],
      startsWith('https://example.test/new.jpg?v='),
    );
    expect(app.user['image_url'], app.user['profile_img_url']);
    expect(
      fixture.requests.where((r) => r.url.path.contains('userInfo')),
      isEmpty,
    );
    fixture.intercept = (_) async => http.Response('{"data":false}', 200);
    await expectLater(
      controller.photo([4, 5], 'failed.jpg'),
      throwsA(isA<ApiException>()),
    );
    expect(controller.photoPreview, orderedEquals([1, 2, 3]));
    expect(app.user['profile_img'], 'new.jpg');
    expect(controller.photoError, isNotNull);
    fixture.intercept = (_) async => http.Response(
      jsonEncode({
        'file_name': 'retry.jpg',
        'image_url': 'https://example.test/retry.jpg',
      }),
      200,
    );
    await controller.retryPhoto();
    expect(controller.photoError, isNull);
    expect(controller.photoPreview, orderedEquals([4, 5]));
    expect(app.user['profile_img'], 'retry.jpg');
    controller.dispose();
    app.dispose();
  });

  testWidgets(
    'Monto abre teclado al primer toque y conserva foco y valor al aparecer el teclado',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await Fixture().app();
      await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/earn'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Recargar crédito'));
      await tester.tap(find.text('Recargar crédito'));
      await tester.pumpAndSettle();
      final entry = find.widgetWithText(TextFormField, 'Monto de recarga');
      await tester.ensureVisible(entry);
      tester.testTextInput.log.clear();
      await tester.tap(entry);
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(
        tester.testTextInput.log.any((c) => c.method == 'TextInput.show'),
        isTrue,
      );
      await tester.enterText(entry, '120,50');
      for (final inset in [60.0, 160.0, 300.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        await tester.pump(const Duration(milliseconds: 16));
        final field = tester.widget<TextField>(
          find.descendant(of: entry, matching: find.byType(TextField)),
        );
        expect(field.controller!.text, '120,50');
        final editable = tester.widget<EditableText>(
          find.descendant(of: entry, matching: find.byType(EditableText)),
        );
        expect(editable.focusNode.hasFocus, isTrue);
        expect(field.enableSuggestions, isFalse);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Al seleccionar subir comprobante / galería, las barras del sistema se colocan en blanco',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 34);
      addTearDown(tester.view.reset);
      final app = await Fixture().app();
      await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/earn'));
      await tester.pumpAndSettle();

      Color bar(String key) =>
          tester.widget<ColoredBox>(find.byKey(Key(key))).color;

      // Status bar starts green
      expect(bar('system-status-background'), const Color(0xFF006B2D));

      final context = tester.element(find.byType(Scaffold).first);
      final restore = requestWhiteSystemBars(context);
      await tester.pump();

      // System bars are white when requested
      expect(bar('system-status-background'), Colors.white);
      expect(bar('system-navigation-background'), Colors.white);

      restore();
      await tester.pump();

      // Restored back
      expect(bar('system-status-background'), const Color(0xFF006B2D));
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
