import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/store_app.dart';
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
      StoreApi(config, session),
      push: PushService(),
    );
    await app
        .loadLocale()
        .timeout(const Duration(seconds: 4))
        .catchError((Object _) {});
    runApp(StoreApp(app: app, loadLocale: false));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No se pudo iniciar la app. Revisa la configuración e intenta nuevamente.',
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
