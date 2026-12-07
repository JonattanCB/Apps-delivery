import '../models/json.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class CatalogController {
  CatalogController(this._api, this._storage, this._cacheLocale);
  final Api _api;
  final AppStorage _storage;
  final Future<void> Function(Json) _cacheLocale;
  Future<Json> homepage([dynamic category = 0]) async {
    final response = await _api.homepage(category);
    final data = object(response['data']);
    final stores = rows(data['store']);
    final existing = stores.map((s) => string(s['id'])).toSet();
    final eligible = values(data['eligible_store_ids'])
        .map((id) => string(id))
        .toSet();
    for (final entry in rows(data['search_data'])) {
      final id = string(entry['id']);
      if (truth(entry['item']) ||
          id.isEmpty ||
          existing.contains(id) ||
          (eligible.isNotEmpty && !eligible.contains(id))) {
        continue;
      }
      stores.add({
        ...entry,
        'address': entry['address'] ?? '',
        'open': entry['open'] ?? true,
        'dtime': entry['dtime'] ?? '25-35 min',
        'rating': entry['rating'] ?? '0.0',
        'currency':
            entry['currency'] ?? object(data['setting'])['currency'] ?? 'S/ ',
      });
      existing.add(id);
    }
    data['store'] = stores;
    await _cacheLocale(data);
    await _storage.setJson('trend_data', data['trend'] ?? []);
    await _storage.setJson('all_data', data['search_data'] ?? []);
    return {...response, 'data': data};
  }

  Future<Json> getStore(dynamic id) => _api.getStore(id);
  Future<Json> getSearch(dynamic id) => _api.getSearch(id);
  Future<Json> item(dynamic id) async {
    final response = await _api.item(id);
    await _cacheLocale(response);
    return response;
  }
}
