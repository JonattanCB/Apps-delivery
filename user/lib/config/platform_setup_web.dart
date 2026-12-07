import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'app_config.dart';

Future<void> configurePlatforms(AppConfig config) async {
  final loaded = Completer<void>();
  final script = web.HTMLScriptElement()
    ..src = Uri.parse(config.get('GOOGLE_MAPS_JS_URL'))
        .replace(
          queryParameters: {
            'key': config.mapsKey,
            'libraries': 'places',
            'language': 'es',
            'region': 'PE',
          },
        )
        .toString();
  script.onload = ((web.Event _) {
    loaded.complete();
  }).toJS;
  script.onerror = ((web.Event _) {
    loaded.completeError(StateError('No se pudo cargar Google Maps.'));
  }).toJS;
  web.document.head!.append(script);
  try {
    await loaded.future.timeout(const Duration(seconds: 15));
  } catch (_) {
    /* Other screens remain available when Maps is offline. */
  }
}
