import '../models/json.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class CheckoutController {
  CheckoutController(this._api, this._storage);
  final Api _api;
  final AppStorage _storage;
  Future<Json> checkDeliveryRange(dynamic lat, dynamic lng) =>
      _api.checkDeliveryRange(lat, lng);
  Future<Json> order(Json payload) async {
    if (!_storage.authenticated) {
      throw const ApiException('Inicia sesión para continuar');
    }
    final response = await _api.order(payload);
    if (truth(response['error'])) {
      throw ApiException(
        string(response['msg'], 'No se pudo completar el pedido.'),
      );
    }
    return response;
  }
}
