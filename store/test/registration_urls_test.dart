import 'package:flutter_test/flutter_test.dart';
import 'package:store/config/app_config.dart';

void main() {
  test(
    'web registrations follow the configured domain without the API prefix',
    () {
      for (final host in [
        'http://192.168.18.32:8000',
        'https://tienda.example',
      ]) {
        final config = AppConfig({
          'API_URL': '$host/api/',
          'SITE_URL': '$host/',
        });
        expect(config.registrationUrl.toString(), '$host/partners/restaurants');
        expect(
          config.businessRegistrationUrl.toString(),
          '$host/partners/business',
        );
        expect(config.apiUrl, '$host/api/store/');
      }
    },
  );
}
