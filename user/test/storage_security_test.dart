import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:user_app_flutter/services/storage_service.dart';

void main() {
  test(
    'El token heredado se migra al almacén seguro y no queda en preferencias',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({
        'user_id': '7',
        'access_token': 'legacy-secret',
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = AppStorage(prefs);
      await storage.initialize();
      expect(storage.get('access_token'), 'legacy-secret');
      expect(prefs.containsKey('access_token'), isFalse);
      final reopened = AppStorage(prefs);
      await reopened.initialize();
      expect(reopened.get('access_token'), 'legacy-secret');
      await reopened.setJson('user_data', {
        'id': 7,
        'name': 'Perfil',
        'password': 'private',
        'reset_token': 'secret',
      });
      expect(reopened.json('user_data'), {'id': 7, 'name': 'Perfil'});
      await reopened.clearPersonalData();
      expect(prefs.getKeys(), isEmpty);
      expect(
        await const FlutterSecureStorage().read(key: AppStorage.tokenKey),
        isNull,
      );
    },
  );
  test(
    'Una reinstalación no recupera una sesión huérfana del Keychain',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        AppStorage.tokenKey: 'old-installation-token',
      });
      SharedPreferences.setMockInitialValues({});
      final storage = AppStorage(await SharedPreferences.getInstance());
      await storage.initialize();
      expect(storage.has('access_token'), isFalse);
      expect(storage.authenticated, isFalse);
      expect(
        await const FlutterSecureStorage().read(key: AppStorage.tokenKey),
        isNull,
      );
    },
  );
}
