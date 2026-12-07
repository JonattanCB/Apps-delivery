import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/delivery_app.dart';
import 'config/app_config.dart';
import 'config/system_ui.dart';
import 'controllers/app_controller.dart';
import 'services/api_service.dart';
import 'services/session_store.dart';
import 'services/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(appSystemOverlay);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  try {
    final config = await AppConfig.load();
    final session = SessionStore(
      await SharedPreferences.getInstance(),
      SecureTokenVault(),
    );
    await session.initialize();
    final app = AppController(
      config,
      session,
      DeliveryApi(config, session),
      push: PushService(),
    );
    // Keep the native branded launch visible until the initial session is known.
    // The first Flutter page is then the login or home, without a second splash.
    await Future.wait([
      app
          .loadLocale()
          .timeout(const Duration(seconds: 4))
          .catchError((Object _) {}),
      if (session.authenticated)
        app.prepareAvailability().catchError((Object _) {}),
    ]);
    runApp(DeliveryApp(app: app, startupPrepared: true));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No pudimos iniciar la aplicación. Revisa la configuración e intenta nuevamente.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
