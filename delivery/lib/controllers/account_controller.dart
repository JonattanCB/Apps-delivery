import 'dart:convert';
import 'dart:typed_data';

import '../models/json.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class AccountController extends BaseController {
  AccountController(this.app);
  final AppController app;
  Uint8List? photoPreview;
  String? photoError;
  Uint8List? _pendingPhoto;
  String? _pendingFilename;
  Future<void> retryPhoto() async {
    final bytes = _pendingPhoto;
    final filename = _pendingFilename;
    if (bytes != null && filename != null) await photo(bytes, filename);
  }

  Future<bool> load() => run(() async {
    final response = await app.api.profile();
    await app.cache(response);
    final user = object(response['data']);
    if (present(user['id'])) await app.cacheUser(user);
  });
  Future<void> photo(List<int> bytes, String filename) async {
    final previous = photoPreview;
    photoError = null;
    _pendingPhoto = Uint8List.fromList(bytes);
    _pendingFilename = filename;
    photoPreview = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    if (!disposed) notifyListeners();
    try {
      final response = await app.api.upload(
        'updateProfilePhoto',
        {'user_id': app.session.id, 'id': app.session.id},
        'profile_img',
        bytes,
        filename,
      );
      if (response['data'] == false ||
          response['data'] == 'error' ||
          (!present(response['file_name']) &&
              !present(response['image_url']))) {
        throw ApiException(
          string(
            response['message'],
            'No se pudo actualizar la foto. Intenta nuevamente.',
          ),
        );
      }
      // Both URL fields must point to the new photo: the profile prioritizes profile_img_url.
      final raw = string(response['image_url']);
      final url = raw.isEmpty
          ? null
          : Uri.parse(raw)
                .replace(
                  queryParameters: {
                    ...Uri.parse(raw).queryParameters,
                    'v': DateTime.now().microsecondsSinceEpoch.toString(),
                  },
                )
                .toString();
      await app.session.saveUser({
        ...app.user,
        'profile_img': response['file_name'] ?? app.user['profile_img'],
        'profile_img_url': url,
        'image_url': url,
      });
      _pendingPhoto = null;
      _pendingFilename = null;
    } catch (error) {
      photoError = error is ApiException
          ? error.message
          : 'No se pudo guardar la foto. Intenta nuevamente.';
      photoPreview = previous;
      if (!disposed) notifyListeners();
      rethrow;
    }
  }

  Future<void> update(Json fields) async {
    await app.api.post(
      'updateInfo',
      {'user_id': app.session.id, 'data': jsonEncode(fields)},
      query: {'user_id': app.session.id},
    );
    await app.session.saveUser({...app.user, ...fields});
  }

  Future<String> requestReset(String email) async {
    final response = await app.api.post('forgot', {'email': email.trim()});
    return string(response['user_id']);
  }

  Future<void> reset(String id, String otp, String password) async {
    if (password.length < 8) {
      throw const ApiException(
        'La contraseña debe tener al menos 8 caracteres.',
      );
    }
    await app.api.post('updatePassword', {
      'user_id': id,
      'otp': otp.trim(),
      'password': password,
    });
    await app.session.clear();
  }
}
