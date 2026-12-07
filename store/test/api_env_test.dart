import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:store/config/app_config.dart';
import 'package:store/services/api_service.dart';

import 'fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'all API operations and multipart follow the configured environment',
    () async {
      final fixture = await Fixture.create();
      for (final base in [
        'http://192.168.18.32:8000/api/',
        'https://nuevo.example/backend/api/',
      ]) {
        final urls = <Uri>[];
        final api = StoreApi(
          AppConfig({
            'API_URL': base,
            'SITE_URL': 'https://web.example/',
            'STORE_API_PATH': 'store/',
          }),
          fixture.app.session,
          client: MockClient((request) async {
            urls.add(request.url);
            return http.Response('{"data":true}', 200);
          }),
        );
        await api.locale();
        await api.homepage();
        await api.profile();
        await api.availability(true);
        await api.orders();
        await api.process('1', 1);
        await api.pickup('1', '123456');
        await api.couriers('1');
        await api.catalog();
        await api.categories();
        await api.saveCategory({'name': 'Test'});
        await api.deleteCategory('1');
        await api.productStatus('1', true);
        await api.deleteProduct('1');
        await api.addons('1');
        await api.saveAddons('1', []);
        await api.saveProduct({'name': 'Test'});
        await api.saveProduct(
          {'name': 'Test'},
          id: '1',
          photo: [1],
          filename: 'photo.jpg',
        );
        await api.updateProfile({'name': 'Test'});
        await api.updatePhoto([1], 'photo.jpg');
        await api.plans();
        await api.renew('1');
        await api.signup({'name': 'Test'});
        await api.resetRequest('test@example.invalid');
        await api.resetPassword('1', '123456', 'test-only');
        await api.post('login', {
          'email': 'test@example.invalid',
          'password': 'test-only',
        });
        expect(urls, hasLength(26));
        for (final url in urls) {
          expect(
            url.toString().startsWith('${base}store/'),
            true,
            reason: url.toString(),
          );
        }
        api.close();
      }
      fixture.app.dispose();
    },
  );
}
