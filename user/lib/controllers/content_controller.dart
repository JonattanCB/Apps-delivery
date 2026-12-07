import '../models/json.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class ContentController {
  ContentController(this._api, this._storage);
  final Api _api;
  final AppStorage _storage;
  Future<Json> welcome() async {
    final response = await _api.welcome();
    final slides = rows(response['data']);
    if (slides.isNotEmpty) {
      await _storage.setJson('jalate_welcome_slides', slides);
    }
    return response;
  }

  Future<Json> page() => _api.page();
}
