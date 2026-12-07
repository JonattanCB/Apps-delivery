import '../models/json.dart';
import '../services/api_service.dart';

class OrdersController {
  OrdersController(this._api, this._cacheOrders);
  final Api _api;
  final Future<void> Function(List<Json>) _cacheOrders;
  Future<Json> my(dynamic userId) => _api.my(userId);
  Future<Json> runningOrder() async {
    final response = await _api.runningOrder();
    await _cacheOrders(rows(response['data']));
    return response;
  }

  Future<Json> orderDetail(dynamic id) => _api.orderDetail(id);
  Future<Json> cancelOrder(dynamic id) => _api.cancelOrder(id);
  Future<Json> rating(Json payload) => _api.rating(payload);
}
