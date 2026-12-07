import '../models/json.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class AccountController {
  AccountController(this._api, this._storage);
  final Api _api;
  final AppStorage _storage;
  Future<Json> userInfo({dynamic store = 0, dynamic cart = 0}) async {
    final response = await _api.userInfo(store: store, cart: cart);
    if (response['data'] is Map) {
      await _storage.setJson(
        'user_data',
        UserModel.fromJson(response['data']).json,
      );
    }
    return response;
  }

  Future<Json> updateInfo(Json payload) => _api.updateInfo(payload);
  Future<Json> updateProfilePhoto(List<int> bytes, String filename) =>
      _api.updateProfilePhoto(bytes, filename);
}
