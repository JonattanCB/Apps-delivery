import 'package:delivery_flutter_new/services/push_service.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:delivery_flutter_new/config/app_config.dart';
import 'package:delivery_flutter_new/controllers/app_controller.dart';
import 'package:delivery_flutter_new/models/json.dart';
import 'package:delivery_flutter_new/services/api_service.dart';
import 'package:delivery_flutter_new/services/session_store.dart';
import 'package:delivery_flutter_new/services/location_service.dart';
import 'package:geolocator/geolocator.dart';

class MemoryVault implements TokenVault {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async {
    this.value = value;
  }

  @override
  Future<void> delete() async {
    value = null;
  }
}

class FakeLocation extends LocationService {
  @override
  Stream<Position> watch() => const Stream.empty();
  @override
  Future<Position> current({bool requestPermission = false}) async => Position(
    longitude: -75.20,
    latitude: -12.06,
    timestamp: DateTime.now(),
    accuracy: 10,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

class Fixture {
  final requests = <http.Request>[];
  final vault = MemoryVault();
  int status = 3;
  int online = 0;
  bool pickupVerified = false;
  Future<http.Response?> Function(http.Request)? intercept;
  Json get user => {
    'id': 7,
    'name': 'María Repartidora',
    'email': 'maria@example.test',
    'phone': '987654321',
    'online': online,
    'credito_buena_fe': 100,
    'credito_buena_fe_usable': 1,
  };
  Json get summary => {
    'currency': 'S/ ',
    'current_credit': 100,
    'credit_usable': 1,
    'month_earn': 92,
    'total_earn': 192,
    'completed_orders': 2,
    'max_recharge': 400,
    'credit_payments': [],
    'recent_movements': [],
    'pending_commission_details': [],
    'openpay': {'merchant_id': 'test', 'public_key': 'public', 'sandbox': true},
  };
  Json get order => {
    'id': 21,
    'st': status,
    'store': 'Sabores de Huancayo',
    'currency': 'S/ ',
    'total': 110,
    'payable': 110,
    'pay': 1,
    'date': '6 nov 2026',
    'pickup_otp_verified': pickupVerified,
    'delivery_otp_verified': false,
    'items': [
      {'item': 'Almuerzo', 'price': 100, 'qty': 1, 'addon': []},
    ],
    'user': {
      'name': 'Cliente',
      'address': 'Huancayo, Junín',
      'phone': '987654322',
      'd_charges': 10,
      'subtotal_productos': 100,
      'estado_liquidacion': 'pendiente',
      'monto_comision_app': 2,
    },
    'store_data': {
      'id': 8,
      'name': 'Sabores de Huancayo',
      'address': 'Centro de Huancayo',
      'phone': '987654323',
    },
  };
  Future<AppController> app({
    bool authenticated = true,
    LocationService? location,
    PushService? push,
  }) async {
    SharedPreferences.setMockInitialValues({'user_data': jsonEncode(user)});
    vault.value = authenticated ? 'test-token' : null;
    final session = SessionStore(await SharedPreferences.getInstance(), vault);
    await session.initialize();
    final config = AppConfig({
      'API_URL': 'https://example.test/api/',
      'SITE_URL': 'https://example.test/',
      'DEFAULT_CURRENCY': 'S/ ',
      'LANGUAGE_ID': '9',
      'GOOGLE_MAPS_API_KEY': '',
      'GOOGLE_MAPS_DIRECTIONS_URL': 'https://www.google.com/maps/dir/',
      'WHATSAPP_URL': 'https://wa.me/',
    });
    final api = DeliveryApi(
      config,
      session,
      client: MockClient((request) async {
        requests.add(request);
        final custom = await intercept?.call(request);
        if (custom != null) return custom;
        final endpoint = request.url.path.replaceFirst('/api/dboy/', '');
        if (endpoint == 'setStatus') {
          online = int.parse(request.url.queryParameters['online']!);
        }
        Json response = switch (endpoint) {
          'getLang' => {
            'text': {},
            'setting': {
              'email': 'ayuda@example.test',
              'phone': '987654321',
              'whatsapp': '51987654321',
            },
          },
          'login' => {
            'msg': 'done',
            'user': user,
            'access_token': 'new-token',
            'expires_at': DateTime.now()
                .add(const Duration(days: 1))
                .toIso8601String(),
          },
          'homepage' => {
            'data': [order],
            'dboy': user,
            'summary': summary,
          },
          'my' => {
            'data': [order],
            'summary': summary,
          },
          'orderDetail' => {'data': order, 'summary': summary},
          'userInfo/7' => {'data': user, 'summary': summary},
          'earn' => {'data': summary},
          'create-credit-payment' || 'verify-credit-payment' => {
            'data': {
              'charge_id': 'charge-1',
              'reference': 'REF123',
              'status': 'in_progress',
              'credited': false,
            },
            'summary': summary,
          },
          'forgot' => {'msg': 'done', 'user_id': 7},
          _ => {'data': true, 'msg': 'done'},
        };
        if (endpoint == 'accept') {
          status = 3;
          response = {
            'order': order,
            'data': [order],
            'summary': summary,
          };
        }
        if (endpoint == 'verify-pickup-otp') {
          pickupVerified = true;
          status = 4;
          response = {'order': order};
        }
        if (endpoint == 'startRide') {
          status = 4;
          response = {'order': order};
        }
        if (endpoint == 'complete-order') {
          status = 5;
          response = {'order': order, 'summary': summary};
        }
        return http.Response(
          jsonEncode(response),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    return AppController(
      config,
      session,
      api,
      location: location ?? FakeLocation(),
      push: push,
    );
  }
}
