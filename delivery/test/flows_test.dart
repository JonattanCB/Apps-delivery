import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery_flutter_new/app/delivery_app.dart';
import 'package:delivery_flutter_new/views/widgets/ui.dart';

import 'fixtures.dart';

class OfflineCardFixture extends Fixture {
  @override
  Map<String, dynamic> get summary => {
    ...super.summary,
    'openpay': {
      'enabled': false,
      'merchant_id': 'test',
      'public_key': 'public',
    },
    'deposit_account': 'Cuenta de prueba para depósitos',
    'credit_payments': [
      {
        'charge_id': 'test-1',
        'status': 'failed',
        'credited': false,
        'amount': 10,
      },
    ],
  };
}

void main() {
  testWidgets(
    'La billetera respeta el estado de Openpay y muestra el depósito enviado por el servidor',
    (tester) async {
      tester.view.physicalSize = const Size(390, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await OfflineCardFixture().app();
      await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/earn'));
      await tester.pumpAndSettle();
      final recharge = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Recargar crédito'),
      );
      expect(recharge.onPressed, isNull);
      expect(find.text('Cuenta de prueba para depósitos'), findsOneWidget);
      expect(find.text('Recarga rechazada'), findsOneWidget);
      expect(find.text('Verificar pago'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
  testWidgets(
    'Abre directamente y la cabecera controla disponibilidad en las cuatro secciones',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await Fixture().app();
      await tester.pumpWidget(DeliveryApp(app: app));
      await tester.pumpAndSettle();
      expect(find.textContaining('Hola,'), findsOneWidget);
      expect(find.textContaining('Preparando'), findsNothing);
      expect(find.byType(CourierHeader), findsOneWidget);
      expect(find.text('Desconectado'), findsOneWidget);
      await tester.tap(find.text('Desconectado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(app.online, isFalse);
      await tester.tap(find.text('Desconectado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Conectarme'));
      await tester.pumpAndSettle();
      expect(app.online, isTrue);
      for (final label in ['Pedidos', 'Billetera', 'Mi perfil']) {
        await tester.tap(
          find.descendant(
            of: find.byType(RiderNavigation),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CourierHeader), findsOneWidget);
        expect(find.text('Conectado'), findsOneWidget);
      }
      await tester.tap(find.text('Conectado'));
      await tester.pumpAndSettle();
      expect(app.online, isFalse);
      expect(find.text('Desconectado'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'El formulario inicia sesión y permite abrir historial y perfil',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final fixture = Fixture();
      final app = await fixture.app(authenticated: false);
      await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/login'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'maria@example.test');
      await tester.enterText(fields.at(1), 'clave-test');
      final login = find.widgetWithText(FilledButton, 'Iniciar sesión');
      await tester.ensureVisible(login);
      await tester.tap(login);
      await tester.pumpAndSettle();
      expect(app.session.authenticated, isTrue);
      expect(find.textContaining('Hola,'), findsOneWidget);
      await tester.tap(find.text('Pedidos').last);
      await tester.pumpAndSettle();
      expect(find.text('Mis pedidos'), findsOneWidget);
      await tester.tap(find.text('Mi perfil').last);
      await tester.pumpAndSettle();
      expect(find.text('Cambiar foto'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
  testWidgets(
    'Confirmar el código de recojo inicia la entrega sin un segundo paso',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final fixture = Fixture();
      final app = await fixture.app();
      await tester.pumpWidget(
        DeliveryApp(app: app, initialRoute: '/detail/21'),
      );
      await tester.pumpAndSettle();
      final entry = find.byWidgetPredicate(
        (w) => w is Entry && w.label == 'Código de recojo',
      );
      await tester.scrollUntilVisible(entry, 350);
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: entry,
        matching: find.byType(TextFormField),
      );
      await tester.enterText(field, '123456');
      final validate = find.text('Confirmar recojo e iniciar entrega');
      await tester.ensureVisible(validate);
      await tester.tap(validate);
      await tester.pumpAndSettle();
      final start = find.widgetWithText(FilledButton, 'Iniciar entrega');
      expect(start, findsNothing);
      expect(fixture.status, 4);
      expect(find.text('Código de recojo'), findsNothing);
      expect(
        fixture.requests
            .where((r) => r.url.path.endsWith('verify-pickup-otp'))
            .length,
        1,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );
}
