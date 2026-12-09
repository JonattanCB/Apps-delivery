import '../models/json.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class ContentController {
  ContentController(this._api, this._storage);
  final Api _api;
  final AppStorage _storage;
  static List<Json> welcomeSlides(dynamic data) {
    final slides = rows(data);
    // Legacy deployments return a complete campaign for the Mexican market.
    final legacyMarket = RegExp(r'\ben m[eé]xico\b', caseSensitive: false);
    if (slides.any(
      (slide) => legacyMarket.hasMatch("${slide['title']} ${slide['text']}"),
    )) {
      return [];
    }
    return slides;
  }

  Future<Json> welcome() async {
    final response = await _api.welcome();
    final slides = welcomeSlides(response['data']);
    if (slides.isNotEmpty) {
      await _storage.setJson('jalate_welcome_slides', slides);
    }
    return {...response, 'data': slides};
  }

  Future<Json> page() => _api.page();
}
