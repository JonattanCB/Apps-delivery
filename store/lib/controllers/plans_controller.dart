import '../models/json.dart';
import '../models/product.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class PlansController extends BaseController {
  PlansController(this.app);
  final AppController app;
  Json current = {};
  List<StorePlan> plans = [];
  Future<void> fetch() async {
    final data = object((await app.api.plans())['data']);
    current = object(data['my']);
    plans = rows(data['plan']).map(StorePlan.new).toList();
  }

  Future<bool> load() => run(fetch);
  Future<void> renew(
    StorePlan plan, {
    int method = 3,
    String reference = '',
  }) async {
    await app.api.renew(plan.id, method: method, reference: reference);
    await fetch();
  }
}
