import '../models/json.dart';
import '../models/store_order.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class OrdersController extends BaseController {
  OrdersController(this.app);
  final AppController app;
  List<StoreOrder> current = [], completed = [], cancelled = [];
  Json overview = {};
  Future<bool> load() => run(() async {
    final data = await app.api.orders();
    current = rows(data['data']).map(StoreOrder.new).toList();
    completed = rows(data['complete']).map(StoreOrder.new).toList();
    cancelled = rows(data['cancel']).map(StoreOrder.new).toList();
    overview = object(data['overview']);
    await app.cache(data);
  });
  StoreOrder? find(String id) => [
    ...current,
    ...completed,
    ...cancelled,
  ].where((o) => o.id == id).firstOrNull;
  Future<void> process(StoreOrder order, int status, {String? courier}) async {
    if (![1, 2, 3].contains(status)) {
      throw const ApiException(
        'Esta acción no está disponible para la tienda.',
      );
    }
    if ([1, 2].contains(status) && order.status != 0) {
      throw const ApiException('Actualiza el pedido antes de continuar.');
    }
    if (status == 3 &&
        (order.status != 1 || courier == null || courier.isEmpty)) {
      throw const ApiException(
        'Confirma el pedido y selecciona un repartidor.',
      );
    }
    await app.api.process(order.id, status, courier: courier);
    final data = await app.api.orders();
    current = rows(data['data']).map(StoreOrder.new).toList();
    completed = rows(data['complete']).map(StoreOrder.new).toList();
    cancelled = rows(data['cancel']).map(StoreOrder.new).toList();
    overview = object(data['overview']);
    await app.cache(data);
  }
}
