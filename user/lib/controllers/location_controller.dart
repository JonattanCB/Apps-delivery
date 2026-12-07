import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../config/app_config.dart';
import '../models/json.dart';
import '../services/api_service.dart';
import '../services/maps_service.dart';
import '../services/storage_service.dart';

class LocationController {
  LocationController(Api api, AppConfig config, this._storage)
    : _api = api,
      maps = MapsService(config, api);
  final Api _api;
  final AppStorage _storage;
  final MapsService maps;
  Future<Json> city() async {
    final response = await _api.city();
    await _storage.setJson('city_cache', rows(response['data']));
    return response;
  }

  Future<Json> saveAddress(Json payload) => _api.saveAddress(payload);
  Future<LatLng> current({bool requestPermission = true}) =>
      maps.current(requestPermission: requestPermission);
  Future<List<Json>> search(String input) => maps.search(input);
  Future<Json> geocode({LatLng? point, String? placeId}) =>
      maps.geocode(point: point, placeId: placeId);
  Future<bool> openAppSettings() => maps.openAppSettings();
  Future<bool> openLocationSettings() => maps.openLocationSettings();
}
