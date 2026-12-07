import '../models/json.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class AddonsController extends BaseController {
  AddonsController(this.app, this.itemId);
  final AppController app;
  final String itemId;
  List<Json> groups = [];
  Future<bool> load() => run(() async {
    groups = rows((await app.api.addons(itemId))['data']);
  });
  void select(Json group, Json option, bool value) {
    final options = rows(group['options']);
    for (final row in options) {
      if (string(row['id']) == string(option['id'])) {
        row['selected'] = value;
      }
    }
    group['options'] = options;
    notifyListeners();
  }

  Future<void> save(List<Json> configuration) async {
    for (final group in configuration) {
      if (number(group['selection_limit']) < 0 ||
          number(group['free_limit']) < 0) {
        throw const ApiException('Los límites no pueden ser negativos.');
      }
    }
    await app.api.saveAddons(itemId, configuration);
  }
}
