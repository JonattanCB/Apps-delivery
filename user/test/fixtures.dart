import 'package:user_app_flutter/services/push_service.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:user_app_flutter/services/api_service.dart';
import 'package:user_app_flutter/controllers/app_controller.dart';
import 'package:user_app_flutter/config/app_config.dart';
import 'package:user_app_flutter/models/json.dart';
import 'package:user_app_flutter/services/storage_service.dart';

class FixtureServer {
  Future<http.Response?> Function(http.Request)? intercept;
  int quantity = 1;
  bool withOptions = false;
  final requests = <http.Request>[];
  Json get user => {
    'id': 7,
    'name': 'María López',
    'email': 'maria@example.test',
    'phone': '2223356902',
    'wallet': 0,
  };
  Json get store => {
    'id': 8,
    'name': 'Sabores de casa',
    'img': 'assets/bg.jpg',
    'address': 'Centro, Huancayo',
    'open': true,
    'rating': '4.8',
    'currency': 'S/ ',
    'dtime': '25-35 min',
    'cates': 'Comida mexicana',
    'per_person': '120',
    'open_time': '09:00',
    'close_time': '22:00',
    'phone': '2223356902',
    'whatsapp_new_order': 1,
  };
  Json get product => {
    'id': 10,
    'store_id': 8,
    'cate_id': 1,
    'name': 'Hamburguesa especial',
    'desc': 'Hamburguesa con queso y vegetales frescos',
    'img': 'assets/b.jpeg',
    'price': 80,
    'mrp': 95,
    'stock': true,
    'count': withOptions ? 2 : 1,
    if (withOptions) 's_price': 80,
    if (withOptions) 'm_price': 100,
    'addon': [],
  };
  Json get cart => {
    'store': store,
    'store_meta': store,
    'currency': 'S/ ',
    'open': true,
    'discount': 0,
    'tax_value': 0,
    'd_charges': 20,
    'item_total': quantity * 80,
    'total': quantity * 80 + 20,
    'data': quantity == 0
        ? []
        : [
            {
              'id': 100,
              'item_id': 10,
              'store_id': 8,
              'item': 'Hamburguesa especial',
              'img': 'assets/b.jpeg',
              'price': 80,
              'qty': quantity,
              'qty_type': 0,
              'addon': [],
            },
          ],
  };
  Json get home => {
    'store': [store],
    'trend': [store],
    'slider': [],
    'category': [
      {'id': 1, 'name': 'Restaurantes', 'img': 'assets/res.png'},
      {'id': 2, 'name': 'Mercado', 'img': 'assets/gro.png'},
    ],
    'category_children': {},
    'search_data': [
      store,
      {...product, 'item': true, 'store_name': store['name']},
    ],
    'eligible_store_ids': [8],
    'running': 0,
    'count': quantity,
    'setting': {'currency': 'S/ ', 'verify_type': 0},
    'text': {},
    'country': [
      {'code': '51', 'name': 'Perú'},
    ],
  };
  Future<AppController> app({
    bool authenticated = true,
    PushService? push,
  }) async {
    SharedPreferences.setMockInitialValues({
      'lid': '0',
      'jalate_user_onboarding_done': '1',
      'lang_data': '{"id":0,"type":0}',
      'setting': jsonEncode(home['setting']),
      'app_text': '{}',
      'country': jsonEncode(home['country']),
      'user_id': authenticated ? '7' : '',
      'user_data': jsonEncode(user),
      'cart_no': '42',
      'cart_store_id': '8',
      'cart_count': '$quantity',
      'current_lat': '-12.0651',
      'current_lng': '-75.2049',
      'current_add': 'Centro, Huancayo',
      'jalate_skip_auto_location_once': '1',
      'checkout_data': jsonEncode(cart),
    });
    final storage = AppStorage(await SharedPreferences.getInstance());
    final config = AppConfig({
      'API_URL': 'https://example.test/api/',
      'WHATSAPP_URL': 'https://wa.me/',
      'GOOGLE_MAPS_URL': 'https://maps.google.com/',
    });
    return AppController(
      config,
      storage,
      Api(
        config,
        storage,
        client: MockClient((request) async {
          requests.add(request);
          final intercepted = await intercept?.call(request);
          if (intercepted != null) return intercepted;
          final endpoint = request.url.path.replaceFirst('/api/', '');
          Json response = switch (endpoint) {
            'homepage' => {'data': home},
            'getLang' => {
              'data': [
                {'id': 0, 'type': 0},
              ],
              'text': {},
              'setting': home['setting'],
            },
            'welcome' => {'data': []},
            'item' => {
              'data': {
                'store': store,
                'item': [product],
                'cate': [
                  {'id': 1, 'name': 'Platillos'},
                ],
              },
              'text': {},
              'setting': home['setting'],
            },
            'cartCount' => {'data': quantity, 'cart': cart['data']},
            'getCart/42' => {'data': cart},
            'getOffer/42' => {
              'data': [
                {'id': 2, 'code': 'JALATE10', 'desc': 'Descuento de prueba'},
              ],
            },
            'userInfo' => {
              'data': user,
              'address': [
                {
                  'id': 20,
                  'lat': -12.0651,
                  'lng': -75.2049,
                  'address': 'Centro, Huancayo',
                },
              ],
              'stock': true,
              'store': store,
              'dates': ['2026-11-05'],
              'times': ['13:00', '14:00'],
              'tips': [5, 10, 15],
              'year': [2026, 2027, 2028],
            },
            'runningOrder' => {'data': []},
            'my' => {
              'data': [
                {
                  'id': 21,
                  'store_data': store,
                  'store': store['name'],
                  'currency': 'S/ ',
                  'total': 100,
                  'date': '05/11/2026',
                  'st': 5,
                  'hasRating': 0,
                  'items': [
                    {
                      'item': 'Hamburguesa especial',
                      'qty': 1,
                      'price': 80,
                      'addon': [],
                    },
                  ],
                  'user': {'d_charges': 20, 'total': 100},
                },
              ],
            },
            'page' => {
              'data': {
                'faq': '<h2>¿Cómo hago un pedido?</h2><p>Selecciona tu tienda y agrega tus productos.</p>',
              },
            },
            'login' => {'msg': 'done', 'user': user},
            'order' => {
              'data': {
                'data': {'id': 99, 'store_id': 8},
              },
            },
            'orderDetail' => {
              'data': {
                'id': 99,
                'st': 1,
                'status': 'confirmed',
                'payment': 1,
                'currency': 'S/ ',
                'total': 100,
                'order': {},
              },
            },
            'check-delivery-range/-12.0651/-75.2049' => {
              'status': true,
              'distance': 1,
              'max_km': 5,
            },
            _ => {'msg': 'done', 'data': []},
          };
          if (endpoint == 'addToCart') {
            quantity++;
            response = {
              'data': {'count': quantity, 'cart': cart},
            };
          }
          if (endpoint.startsWith('updateCart/')) {
            quantity = quantity > 0 ? quantity - 1 : 0;
            response = {'data': cart['data'], 'count': quantity};
          }
          return http.Response(
            jsonEncode(response),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      ),
      push: push,
    );
  }
}
