import '../models/json.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';
import 'orders_controller.dart';

class CouriersController extends BaseController {
  CouriersController(this.app, this.orderId);
  final AppController app;
  final String orderId;
  List<Json> couriers = [];
  Future<bool> load() => run(() async {
    couriers = rows((await app.api.couriers(orderId))['data']);
  });

  Future<void> assign(String courierId) async {
    if (!couriers.any((row) => string(row['id']) == courierId)) {
      throw const ApiException('Selecciona un repartidor disponible.');
    }
    final orders = OrdersController(app);
    try {
      if (!await orders.load()) {
        throw ApiException(orders.error ?? 'No se pudo actualizar el pedido.');
      }
      final order = orders.find(orderId);
      if (order == null) throw const ApiException('No encontramos el pedido.');
      await orders.process(order, 3, courier: courierId);
    } finally {
      orders.dispose();
    }
  }
}
