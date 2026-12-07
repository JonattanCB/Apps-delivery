import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:user_app_flutter/services/api_service.dart';
import 'package:user_app_flutter/controllers/app_controller.dart';
import 'package:user_app_flutter/config/app_config.dart';
import 'package:user_app_flutter/models/json.dart';
import 'package:user_app_flutter/services/storage_service.dart';

void main() {
  test('Se consolidan extras repetidos y se calculan precios por unidad y cantidad', () {
    final cart = normalizeCart({
      'data': [
        {
          'item_id': 1,
          'store_id': 8,
          'price': '10.25',
          'qty': 2,
          'addon': [
            {'id': 2, 'price': '1.50'},
            {'id': 2, 'price': '1.50'},
            {'id': 3, 'price': 2, 'qty': 2},
          ],
        },
        {'item_id': 2, 'store_id': 8, 'price': 5, 'qty': 1, 'addon': []},
      ],
      'discount': 3,
      'tax_value': '1.16',
      'd_charges': '20',
    });
    expect(cart['item_total'], 39.5);
    expect(cart['total'], 57.66);
    expect(rows(rows(cart['data']).first['addon']).length, 2);
    expect(rows(rows(cart['data']).first['addon']).first['qty'], 2);
    expect(mixedStores(cart), isFalse);
  });
  test('El descuento no genera subtotales negativos y los importes inválidos valen cero', () {
    final cart = normalizeCart({
      'data': [
        {'price': '1,200.50', 'qty': 1},
      ],
      'discount': 2000,
      'tax_value': 'inválido',
      'd_charges': 5,
    });
    expect(cart['item_total'], 1200.5);
    expect(cart['total'], 5);
    expect(normalizeCart(null)['data'], isEmpty);
    expect(
      mixedStores({
        'data': [
          {'store_id': 1},
          {'store_id': 2},
        ],
      }),
      isTrue,
    );
  });
  test(
    '.env admite comentarios, comillas y signos igual dentro de una URL',
    () {
      expect(
        AppConfig.parse(
          '# comentario\nAPI_URL="https://example.test/api/"\nTOKEN=a=b\nVACIO=\n',
        ),
        {'API_URL': 'https://example.test/api/', 'TOKEN': 'a=b', 'VACIO': ''},
      );
      expect(() => AppConfig({'API_URL': 'inválida'}), throwsFormatException);
    },
  );
  test(
    'Se conservan sesión, dispositivo, carrito y sincronización de tienda',
    () async {
      SharedPreferences.setMockInitialValues({'lid': '0'});
      final storage = AppStorage(await SharedPreferences.getInstance());
      final config = AppConfig({'API_URL': 'https://example.test/api/'});
      final app = AppController(config, storage, Api(config, storage));
      expect(storage.authenticated, isFalse);
      final device = storage.deviceId, cart = storage.cartNo;
      expect(storage.deviceId, device);
      expect(storage.cartNo, cart);
      await app.signIn({'id': 7, 'name': 'María'});
      expect(storage.authenticated, isTrue);
      await app.syncCart({
        'store_meta': {'id': 8, 'name': 'Tienda'},
        'data': [
          {'item_id': 3, 'store_id': 8, 'qty': 2},
          {'item_id': 4, 'store_id': 8, 'qty': 1},
        ],
      });
      expect(app.cartCount, 3);
      expect(app.storeConflict(9), isTrue);
      expect(app.storeConflict(8), isFalse);
      await app.clearCart();
      expect(app.cartCount, 0);
      expect(app.activeCart, isFalse);
      expect(storage.authenticated, isTrue);
      await storage.set('current_postal_code', '40900');
      expect(storage.postalCode, '40900');
    },
  );
  test('La cobertura usa distancia geográfica y el punto elegido', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = AppStorage(await SharedPreferences.getInstance());
    final config = AppConfig({'API_URL': 'https://example.test/api/'});
    final app = AppController(config, storage, Api(config, storage));
    await storage.setJson('city_cache', [
      {'id': 1, 'lat': 17.2, 'lng': -100.1, 'max_km': 5},
      {'id': 2, 'lat': 20, 'lng': -90, 'max_km': 2},
    ]);
    await app.saveLocation(17.2, -100.1, 'Punto elegido');
    expect(storage.get('city_id'), '1');
    await app.saveLocation(10, -80, 'Fuera de cobertura');
    expect(storage.has('city_id'), isFalse);
    expect(distanceKm(17.2, -100.1, 17.2, -100.1), 0);
  });
  test('El inicio descarta una ubicación antigua de México y conserva una de Perú', () async {
    SharedPreferences.setMockInitialValues({
      'current_lat': '17.2', 'current_lng': '-100.1',
      'current_add': 'Dirección antigua', 'jalate_user_onboarding_done': '1',
    });
    final storage = AppStorage(await SharedPreferences.getInstance());
    final config = AppConfig({'API_URL': 'https://example.test/api/'});
    final app = AppController(config, storage, Api(config, storage));
    await app.initialize();
    expect(storage.hasLocation, isFalse);
    expect(storage.has('jalate_user_onboarding_done'), isFalse);
    await app.saveLocation(-12.0651, -75.2049, 'Huancayo, Perú');
    await app.initialize();
    expect(storage.hasLocation, isTrue);
    expect(storage.get('current_add'), 'Huancayo, Perú');
  });
}
