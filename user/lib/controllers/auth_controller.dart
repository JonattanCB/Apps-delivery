import '../models/json.dart';
import '../services/api_service.dart';

class AuthController {
  AuthController(this._api, this._signIn);
  final Api _api;
  final Future<void> Function(Json) _signIn;
  Future<Json> login(Json payload) async {
    final response = await _api.login(payload);
    if (response['msg'] == 'done') await _signIn(object(response['user']));
    return response;
  }

  Future<Json> signup(Json payload) async {
    final response = await _api.signup(payload);
    if (response['msg'] == 'done' &&
        !truth(response['verification_required']) &&
        number(response['otp']) <= 0) {
      await _signIn(object(response['user']));
    }
    return response;
  }

  Future<Json> verifyUser(dynamic id) async {
    final response = await _api.verifyUser(id);
    if (response['user'] is Map) await _signIn(object(response['user']));
    return response;
  }

  Future<Json> forgot(Json payload) => _api.forgot(payload);
  Future<Json> verify(Json payload) => _api.verify(payload);
  Future<Json> updatePassword(Json payload) => _api.updatePassword(payload);
}
