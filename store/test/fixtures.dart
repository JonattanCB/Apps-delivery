import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:store/config/app_config.dart';
import 'package:store/controllers/app_controller.dart';
import 'package:store/models/json.dart';
import 'package:store/services/api_service.dart';
import 'package:store/services/session_store.dart';
import 'package:store/services/push_service.dart';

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

class Fixture {
  Fixture(this.app, this.requests, this.vault);
  final AppController app;
  final List<http.Request> requests;
  final MemoryVault vault;
  static Future<Fixture> create({
    bool authenticated = true,
    PushService? push,
    Future<http.Response> Function(http.Request)? handler,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final vault = MemoryVault();
    final session = SessionStore(prefs, vault);
    final config = AppConfig({
      'API_URL': 'https://backend.example.invalid/api/',
      'SITE_URL': 'https://backend.example.invalid/',
      'STORE_API_PATH': 'store/',
      'LANGUAGE_ID': '9',
      'GOOGLE_MAPS_API_KEY': '',
      'POLL_SECONDS': '300',
      'ONESIGNAL_APP_ID': '11111111-1111-1111-1111-111111111111',
    });
    final requests = <http.Request>[];
    var store = <String, dynamic>{
      'id': 7,
      'name': 'La Esquina',
      'email': 'tienda@example.test',
      'phone': '999123456',
      'open': 0,
      'delivery_by': 1,
      'address': 'Av. Los Comercios 120',
      'lat': -12.06,
      'lng': -75.20,
      'fix_km': '2',
      'fix_amount': '5',
      'per_km': '1.5',
      'max_km': '8',
    };
    final products = <Json>[
      {
        'id': 10,
        'name': 'Menú del día',
        'desc': 'Entrada, plato de fondo y bebida',
        'img': '',
        'cate_id': 1,
        'cate_name': 'Almuerzos',
        'status': 0,
        'food_type': 0,
        'sort_no': 1,
        'variants': [
          {'unit': 'Personal', 'price': '18.50'},
        ],
      },
      {
        'id': 11,
        'name': 'Jugo de fruta',
        'desc': 'Preparado al momento',
        'img': '',
        'cate_id': 2,
        'cate_name': 'Bebidas',
        'status': 1,
        'variants': [
          {'unit': 'Vaso', 'price': '7.00'},
        ],
      },
    ];
    final categories = <Json>[
      {'id': 1, 'name': 'Almuerzos', 'status': 0, 'sort_no': 1},
      {'id': 2, 'name': 'Bebidas', 'status': 0, 'sort_no': 2},
    ];
    final active = <Json>[
      {
        'id': 101,
        'name': 'Andrea Pérez',
        'phone': '999555444',
        'address': 'Jr. Las Flores 210',
        'status': 0,
        'total': 39.5,
        'currency': 'S/ ',
        'pay': 1,
        'otp': 1,
        'date': '13/11/2026',
        'time': '12:30',
        'items': [
          {'item': 'Menú del día', 'qty': 2, 'type': 'Personal', 'price': 18.5},
        ],
      },
      {
        'id': 102,
        'name': 'Luis Martínez',
        'phone': '999333222',
        'address': 'Av. Real 350',
        'status': 1,
        'total': 21.0,
        'currency': 'S/ ',
        'pay': 1,
        'otp': 1,
        'pickup_otp': '654321',
        'pickup_otp_verified': false,
        'items': [
          {'name': 'Menú del día', 'qty': 1, 'price': 18.5},
        ],
      },
    ];
    final client = MockClient((req) async {
      requests.add(req);
      if (handler != null) return handler(req);
      final path = req.url.path.split('/').last;
      Json result = {};
      switch (path) {
        case 'getLang':
          result = {
            'setting': {
              'currency': 'S/ ',
              'email': 'ayuda@example.test',
              'phone': '999000111',
            },
            'text': {},
          };
        case 'login':
          final data = object(jsonDecode(req.body));
          result = data['password'] == 'incorrecta'
              ? {'msg': 'Los datos de acceso son incorrectos.'}
              : {'msg': 'done', 'access_token': 'fixture-token', 'user': store};
        case 'homepage':
          result = {
            'data': active,
            'complete': [
              {
                'id': 90,
                'name': 'María',
                'status': 5,
                'total': 25,
                'currency': 'S/ ',
                'items': [],
              },
            ],
            'cancel': [],
            'store': store,
            'overview': {'total': 27, 'complete': 24},
          };
        case 'getItem':
          result = {
            'data': {'item': products, 'cate': categories, 'store': store},
          };
        case 'getCate':
          result = {'data': categories};
        case '7':
          result = {'data': store};
        case '0':
        case '1':
          store = {...store, 'open': int.parse(path)};
          result = {'data': true, 'store': store};
        case 'updateInfo':
          store = {...store, ...object(jsonDecode(req.body))};
          result = {'data': true, 'res': store};
        case 'changeStatus':
          final p = products.firstWhere(
            (p) => string(p['id']) == req.url.queryParameters['id'],
          );
          p['status'] = int.parse(req.url.queryParameters['status']!);
          result = {'data': true};
        case 'orderProcess':
          final order = active.firstWhere(
            (o) => string(o['id']) == req.url.queryParameters['id'],
          );
          order['status'] = int.parse(req.url.queryParameters['status']!);
          result = {'data': order['status'], 'order': order};
        case 'verify-pickup-otp':
          final data = object(jsonDecode(req.body));
          if (data['otp'] != '654321') {
            return http.Response(
              jsonEncode({
                'error': true,
                'message': 'OTP de recojo incorrecto.',
              }),
              422,
            );
          }
          final order = active.firstWhere(
            (o) => string(o['id']) == string(data['order_id']),
          );
          order['pickup_otp_verified'] = true;
          order['status'] = 4;
          result = {'data': true, 'order': order};
        case 'getDboy':
          result = {
            'data': [
              {'id': 20, 'name': 'Carlos Repartidor', 'phone': '999888777'},
            ],
          };
        case 'addons':
          if (req.method == 'GET') {
            result = {
              'data': [
                {
                  'id': 2,
                  'name': 'Acompañamientos',
                  'type': 0,
                  'selection_limit': 2,
                  'free_limit': 1,
                  'options': [
                    {
                      'id': 30,
                      'name': 'Ensalada',
                      'price': 0,
                      'selected': true,
                    },
                    {
                      'id': 31,
                      'name': 'Papas extra',
                      'price': 3,
                      'selected': false,
                    },
                  ],
                },
              ],
            };
          } else {
            result = {'data': true};
          }
        case 'myPlan':
          result = {
            'data': {
              'my': {
                'name': 'Plan de la tienda',
                'valid': '30/11/2026',
                'desc': 'Suscripción vigente',
                'feat': ['Pedidos y catálogo'],
              },
              'plan': [
                {
                  'id': 1,
                  'name': 'Esencial',
                  'price': 0,
                  'currency': 'S/ ',
                  'desc': 'Plan de inicio',
                  'time': '1 mes',
                  'feat': ['Catálogo de productos'],
                },
                {
                  'id': 2,
                  'name': 'Negocio',
                  'price': 49,
                  'currency': 'S/ ',
                  'desc': 'Para tu operación diaria',
                  'time': '1 mes',
                  'feat': ['Pedidos y catálogo', 'Soporte'],
                },
              ],
            },
          };
        case 'forgot':
          result = {'msg': 'done', 'user_id': 7};
        case 'updatePassword':
          result = {'msg': 'done'};
        case 'signup':
          result = {'data': 'done', 'store_id': 8};
        case 'addProduct':
          result = {'data': true, 'id': 10};
        default:
          result = {'data': true};
      }
      return http.Response(
        jsonEncode(result),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final app = AppController(
      config,
      session,
      StoreApi(config, session, client: client),
      push: push,
    );
    if (authenticated) {
      await session.saveSession({
        'access_token': 'fixture-token',
        'user': store,
      });
    }
    return Fixture(app, requests, vault);
  }
}
