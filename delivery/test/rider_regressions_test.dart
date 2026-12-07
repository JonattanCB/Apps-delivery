import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:delivery_flutter_new/app/delivery_app.dart';
import 'package:delivery_flutter_new/controllers/orders_controller.dart';
import 'package:delivery_flutter_new/services/api_service.dart';
import 'package:delivery_flutter_new/services/profile_photo.dart';
import 'package:delivery_flutter_new/views/widgets/brand_launch.dart';
import 'package:delivery_flutter_new/views/widgets/order_card.dart';
import 'package:delivery_flutter_new/views/orders/detail_page.dart';

import 'fixtures.dart';

void main() {
  test('Una respuesta anterior no desconecta al repartidor y una carga correcta elimina Reintentar', () async {
    final f = Fixture()..status = 1;
    final app = await f.app();
    final c = OrdersController(app);
    await c.load(home: true);
    await c.run(() async {
      await c.accept(c.orders!.first);
    });
    expect(c.error, contains('Conéctate'));
    await app.setOnline(true);
    await app.cache({
      'dboy': {...f.user, 'online': 0},
    });
    expect(app.online, isTrue);
    expect(app.user['online'], 1);
    await c.load(home: true, silent: true);
    expect(c.error, isNull);
    c.dispose();
    app.dispose();
  });

  test('Aceptar actualiza la lista y un snapshot atrasado no vuelve a ofrecer el pedido', () async {
    final f = Fixture()..status = 1;
    final app = await f.app();
    final c = OrdersController(app);
    await c.load(home: true);
    await app.setOnline(true);
    final assigned = await c.accept(c.orders!.first);
    expect(assigned.status, 3);
    expect(c.orders!.first.status, 3);
    expect(app.previews, isEmpty);
    f.intercept = (r) async => r.url.path.endsWith('/homepage')
        ? http.Response(
            jsonEncode({
              'data': [
                {...f.order, 'st': 1},
              ],
              'dboy': {...f.user, 'online': 0},
              'summary': f.summary,
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          )
        : null;
    await c.load(home: true, silent: true);
    expect(c.orders!.first.status, 3);
    expect(app.previews, isEmpty);
    expect(app.online, isTrue);
    c.dispose();
    app.dispose();
  });

  testWidgets('Al volver de gestionar entrega no reaparece Aceptar pedido', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = Fixture()..status = 1;
    final app = await f.app();
    await app.prepareAvailability();
    await app.setOnline(true);
    await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/home/0'));
    await tester.pumpAndSettle();
    final card = find.byType(OrderCard);
    await tester.scrollUntilVisible(find.text('Aceptar pedido'), 400);
    await tester.ensureVisible(find.text('Aceptar pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aceptar pedido'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.byType(DetailPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(card);
    expect(find.text('Aceptar pedido'), findsNothing);
    expect(find.text('Gestionar entrega'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets(
    'Carga inicial muestra logo fijo y avanza al acceso al terminar',
    (tester) async {
      final pending = Completer<http.Response>();
      final f = Fixture();
      f.intercept = (r) async =>
          r.url.path.endsWith('/getLang') ? pending.future : null;
      final app = await f.app(authenticated: false);
      await tester.pumpWidget(DeliveryApp(app: app));
      await tester.pumpAndSettle();
      expect(find.byType(BrandLaunch), findsOneWidget);
      expect(find.byKey(const Key('splash-logo')), findsOneWidget);
      pending.complete(http.Response('{"setting":{},"text":{}}', 200));
      await tester.pumpAndSettle();
      expect(find.byType(BrandLaunch), findsNothing);
      expect(find.text('Iniciar sesión'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  testWidgets(
    'Cámara pide confirmación y cancelar o denegar no abre ni sube una imagen',
    (tester) async {
      const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
      var requested = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'requestPermissions') {
              requested++;
              return {for (final value in call.arguments as List) value: 0};
            }
            return 0;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final f = Fixture();
      final app = await f.app();
      await tester.pumpWidget(DeliveryApp(app: app, initialRoute: '/account'));
      await tester.pumpAndSettle();
      for (final cancel in [true, false]) {
        await tester.tap(find.text('Cambiar foto'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tomar foto'));
        await tester.pumpAndSettle();
        expect(find.text('Usar la cámara'), findsOneWidget);
        await tester.tap(find.text(cancel ? 'Cancelar' : 'Abrir cámara'));
        await tester.pumpAndSettle();
        expect(requested, cancel ? 0 : 1);
        expect(
          f.requests.where((r) => r.url.path.contains('updateProfilePhoto')),
          isEmpty,
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
      app.dispose();
    },
  );

  test(
    'La foto conserva proporciones y reduce imágenes grandes antes de subir',
    () async {
      for (final size in [const Size(1200, 600), const Size(600, 1200)]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawColor(Colors.green, BlendMode.src);
        final picture = recorder.endRecording();
        final original = await picture.toImage(
          size.width.toInt(),
          size.height.toInt(),
        );
        final data = await original.toByteData(format: ui.ImageByteFormat.png);
        final photo = await ProfilePhoto.read(
          XFile.fromData(data!.buffer.asUint8List(), name: 'foto.jpg'),
        );
        final codec = await ui.instantiateImageCodec(photo.bytes);
        final result = (await codec.getNextFrame()).image;
        expect(result.width, size.width > size.height ? 640 : 320);
        expect(result.height, size.height > size.width ? 640 : 320);
        expect(photo.bytes.length, lessThan(2 * 1024 * 1024));
        result.dispose();
        codec.dispose();
        original.dispose();
        picture.dispose();
      }
    },
  );
  test('La foto se normaliza a PNG y rechaza imágenes dañadas', () async {
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==',
    );
    final photo = await ProfilePhoto.read(
      XFile.fromData(pngBytes, name: 'foto.heic'),
    );
    expect(photo.filename, endsWith('.png'));
    expect(photo.bytes.take(4), orderedEquals([0x89, 80, 78, 71]));
    await expectLater(
      ProfilePhoto.read(
        XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'foto.heic'),
      ),
      throwsA(isA<ApiException>()),
    );
  });
}
