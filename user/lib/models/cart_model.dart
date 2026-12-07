import 'dart:math' as math;

import 'json_value.dart';

/// Server fields are preserved; monetary rules live in the model layer.
class CartModel {
  CartModel.fromJson(dynamic source) : json = normalizeCart(source);
  final Json json;
  List<Json> get items => rows(json['data']);
  double get total => money(json['total']);
  double get delivery => money(json['d_charges']);
  bool get hasMixedStores => mixedStores(json);
  bool get isEmpty => items.isEmpty;
  String get storeId => string(items.firstOrNull?['store_id']);
}

/// Matches the original cart's addon consolidation and price calculation.
Json normalizeCart(dynamic source) {
  final cart = object(source);
  final items = rows(cart['data']).map((item) {
    final addons = <String, Json>{};
    for (final addon in rows(item['addon'])) {
      final key = string(addon['id'] ?? addon['addon_id']);
      final qty = number(addon['qty'] ?? 1);
      if (addons.containsKey(key)) {
        addons[key]!['qty'] = number(addons[key]!['qty']) + qty;
      } else {
        addons[key] = {...addon, 'qty': qty};
      }
    }
    return {...item, 'addon': addons.values.toList()};
  }).toList();
  final subtotal = money(
    items.fold<double>(0, (sum, item) {
      final addons = rows(item['addon']).fold<double>(
        0,
        (sum, addon) =>
            sum + number(addon['price']) * number(addon['qty'] ?? 1),
      );
      return sum + (number(item['price']) + addons) * number(item['qty'] ?? 1);
    }),
  );
  final discount = number(cart['discount']);
  final tax = number(cart['tax_value']);
  final delivery = number(cart['d_charges']);
  return {
    ...cart,
    'data': items,
    'item_total': subtotal,
    'discount': discount,
    'tax_value': tax,
    'd_charges': delivery,
    'total': money(math.max(subtotal - discount, 0) + tax + delivery),
  };
}

bool mixedStores(Json cart) =>
    rows(cart['data'])
        .map((item) => string(item['store_id']))
        .where((id) => id.isNotEmpty)
        .toSet()
        .length >
    1;
