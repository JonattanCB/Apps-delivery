import '../models/json.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class CartController {
  CartController(this._api, this._storage, this._syncCart);
  final Api _api;
  final AppStorage _storage;
  final Future<void> Function(Json) _syncCart;
  Future<Json> load() async {
    final cart = CartModel.fromJson((await _api.getCart())['data']).json;
    await _syncCart(cart);
    return cart;
  }

  Future<Json> getCart() => _api.getCart();
  Future<Json> cartCount(dynamic id) => _api.cartCount(id);
  Future<Json> addToCart(Json payload) => _api.addToCart(payload);
  Future<Json> updateCart(dynamic id, dynamic type, {dynamic cartId}) =>
      _api.updateCart(id, type, cartId: cartId);
  Future<Json> getOffer() => _api.getOffer();
  Future<Json> applyCoupen(dynamic id) => _api.applyCoupen(id);
  Future<Json> removeOffer(dynamic id) => _api.removeOffer(id);
  Future<Json> update(
    Json current,
    Json item,
    int type, {
    bool delete = false,
  }) async {
    if (type == 1 && !delete) {
      final response = await addToCart({
        'cart_no': _storage.cartNo,
        'id': item['item_id'],
        'price': item['price'],
        'qtype': item['qty_type'] ?? item['qtype'] ?? 0,
        'type': 0,
        'addon': rows(item['addon'])
            .map((a) => a['id'] ?? a['addon_id'])
            .toList(),
      });
      final payload = object(response['data']);
      if (truth(payload['error'])) {
        throw ApiException(
          string(payload['msg'], 'No se pudo actualizar el carrito.'),
        );
      }
    } else {
      final duplicates =
          rows(current['data'])
              .where((row) => string(row['item_id']) == string(item['item_id']))
              .length >
          1;
      if (duplicates &&
          (!truth(current['supports_cart_line_updates']) ||
              !present(item['id']))) {
        throw const ApiException(
          'No se puede quitar esta presentación por separado. Puedes vaciar el carrito para cambiarla.',
        );
      }
      final count = delete ? number(item['qty'] ?? 1).toInt() : 1;
      for (var i = 0; i < count; i++) {
        await updateCart(item['item_id'], 0, cartId: item['id']);
      }
    }
    return load();
  }

  Future<Json> clear(Json current) async {
    for (final item in rows(current['data'])) {
      for (var i = 0; i < number(item['qty'] ?? 1); i++) {
        await updateCart(item['item_id'], 0, cartId: item['id']);
      }
    }
    return load();
  }

  Future<void> prepareCheckout(Json cart) async {
    if (!_storage.authenticated) {
      throw const ApiException('Inicia sesión para continuar');
    }
    if (rows(cart['data']).isEmpty) throw const ApiException('Carrito vacío');
    if (mixedStores(cart)) {
      throw const ApiException(
        'Solo puedes ordenar productos de una tienda por pedido.',
      );
    }
    if (cart['open'] == false) {
      throw const ApiException('La tienda está cerrada.');
    }
    await _storage.setJson('checkout_data', cart);
  }
}
