// Isolated native review entry point. Never uses the configured API or user vault.
// Run explicitly with flutter run/build -t tool/preview.dart.
import 'dart:io';
import 'dart:async';

import 'package:store/views/widgets/ui.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:store/app/store_app.dart';
import 'package:store/config/system_ui.dart';

import '../test/fixtures.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(appSystemOverlay);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final fixture = await Fixture.create();
  final route = ValueNotifier('/home');
  runApp(
    ValueListenableBuilder<String>(
      valueListenable: route,
      builder: (_, path, _) => StoreApp(
        key: ValueKey(path),
        app: fixture.app,
        initialRoute: path == '/account-notifications'
            ? '/account'
            : path == '/dialog'
            ? '/home'
            : path,
        loadLocale: false,
      ),
    ),
  );
  final server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    Platform.isIOS ? 8876 : 8877,
  );
  const allowed = [
    '/home',
    '/my',
    '/item',
    '/account',
    '/detail/102',
    '/product/10',
    '/schedule',
    '/plan',
    '/login',
    '/account-notifications',
    '/dialog',
  ];
  await for (final request in server) {
    final path = request.uri.queryParameters['path'];
    if (request.uri.path != '/route' || !allowed.contains(path)) {
      request.response.statusCode = 404;
    } else {
      route.value = path!;
      await Future<void>.delayed(const Duration(milliseconds: 900));
      Element? target;
      void visit(Element element) {
        if (path == '/account-notifications' &&
            element.widget is Text &&
            (element.widget as Text).data == 'Notificaciones') {
          target = element;
        }
        if (path == '/dialog' && element.widget is Scaffold) target = element;
        element.visitChildren(visit);
      }

      WidgetsBinding.instance.rootElement?.visitChildren(visit);
      if (target != null && path == '/account-notifications') {
        await Scrollable.ensureVisible(target!, alignment: .05);
      }
      if (target != null && path == '/dialog') {
        unawaited(
          confirm(
            target!,
            'Cerrar tienda',
            '¿Quieres dejar de recibir pedidos nuevos?',
            action: 'Cerrar tienda',
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      request.response.write('ready');
    }
    await request.response.close();
  }
}
