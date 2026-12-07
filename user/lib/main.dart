import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/jalate_app.dart';
import 'config/app_config.dart';
import 'config/system_ui.dart';
import 'config/platform_setup.dart'
    if (dart.library.js_interop) 'config/platform_setup_web.dart';
import 'controllers/app_controller.dart';
import 'services/api_service.dart';
import 'services/storage_service.dart';
import 'services/push_service.dart';
export 'app/jalate_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(appSystemOverlay);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final config = await AppConfig.load();
  final storage = AppStorage(await SharedPreferences.getInstance());
  final app = AppController(
    config,
    storage,
    Api(config, storage),
    push: PushService(),
  );
  await app.initialize();
  await configurePlatforms(config);
  runApp(JalateApp(state: app));
}
