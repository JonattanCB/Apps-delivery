// Isolated visual review: fixture API and in-memory vault, never production data.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:delivery_flutter_new/app/delivery_app.dart';
import 'package:delivery_flutter_new/config/system_ui.dart';

import '../test/fixtures.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(appSystemOverlay);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final fixture = Fixture();
  final app = await fixture.app();
  final route = ValueNotifier('/home/0');
  runApp(
    ValueListenableBuilder<String>(
      valueListenable: route,
      builder: (_, path, _) => DeliveryApp(
        key: ValueKey(path),
        app: app,
        initialRoute: path,
        startupPrepared: true,
      ),
    ),
  );
  final server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    Platform.isIOS ? 8878 : 8879,
  );
  await for (final request in server) {
    final path = request.uri.queryParameters['path'];
    if (request.uri.path != '/route' ||
        ![
          '/home/0',
          '/my',
          '/detail/21',
          '/order-detail/21',
          '/earn',
        ].contains(path)) {
      request.response.statusCode = 404;
    } else {
      route.value = path!;
      await Future<void>.delayed(const Duration(milliseconds: 900));
      DraggableScrollableController? sheet;
      Element? summary;
      void visit(Element element) {
        if (element.widget is DraggableScrollableSheet) {
          sheet = (element.widget as DraggableScrollableSheet).controller;
        }
        if (element.widget is Text &&
            (element.widget as Text).data == 'Resumen del pedido') {
          summary = element;
        }
        element.visitChildren(visit);
      }

      WidgetsBinding.instance.rootElement?.visitChildren(visit);
      if (request.uri.queryParameters['expand'] == '1' &&
          (sheet?.isAttached ?? false)) {
        await sheet!.animateTo(
          .92,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
      if (request.uri.queryParameters['summary'] == '1' && summary != null) {
        await Scrollable.ensureVisible(
          summary!,
          alignment: .05,
          duration: const Duration(milliseconds: 200),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
      request.response.write('ready');
    }
    await request.response.close();
  }
}
