import '../models/json.dart';
import '../models/schedule.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class AccountController extends BaseController {
  AccountController(this.app);
  final AppController app;
  Json profile = {};
  Future<bool> load() => run(() async {
    profile = object((await app.api.profile())['data']);
    await app.session.saveUser(profile);
  });
  Future<void> update(Json fields) async {
    final data = await app.api.updateProfile(fields);
    profile = object(data['res']);
    if (profile.isEmpty) profile = object((await app.api.profile())['data']);
    await app.session.saveUser(profile);
  }

  Future<void> saveSchedule(Json fields) async {
    final values = ScheduleDay.onlyTimes(fields);
    final error = ScheduleDay.validate(values);
    if (error != null) throw ApiException(error);
    await update(values);
  }

  Future<void> photo(List<int> bytes, String filename) async {
    final data = await app.api.updatePhoto(bytes, filename);
    profile = {
      ...app.user,
      'img': data['file_name'],
      'img_url': data['image_url'],
    };
    await app.session.saveUser(profile);
  }

  Future<String> requestReset(String email) async =>
      string((await app.api.resetRequest(email))['user_id']);
  Future<void> reset(String id, String otp, String password) async {
    if (!RegExp(r'^\d{4,6}$').hasMatch(otp.trim()) || password.length < 8) {
      throw const ApiException(
        'Ingresa el código recibido y una contraseña de al menos 8 caracteres.',
      );
    }
    await app.api.resetPassword(id, otp.trim(), password);
    await app.session.clear();
  }
}
