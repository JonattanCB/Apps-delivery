import '../models/json.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class AuthController extends BaseController {
  AuthController(this.app);
  final AppController app;
  Future<void> login(String email, String password) =>
      app.login(email, password);
  Future<void> signup(Json fields) async {
    if (!present(fields['name']) ||
        !string(fields['email']).contains('@') ||
        string(fields['password']).length < 8) {
      throw const ApiException(
        'Completa los datos y usa una contraseña de al menos 8 caracteres.',
      );
    }
    final data = await app.api.signup(fields);
    if (data['data'] != 'done') {
      throw const ApiException(
        'No se pudo registrar la tienda. Intenta nuevamente.',
      );
    }
  }
}
