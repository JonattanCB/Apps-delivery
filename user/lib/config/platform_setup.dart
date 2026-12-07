import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_config.dart';

Future<void> configurePlatforms(AppConfig config) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await const MethodChannel('jalate/config')
        .invokeMethod<void>('configureMaps', {'key': config.mapsKey});
  }
}
