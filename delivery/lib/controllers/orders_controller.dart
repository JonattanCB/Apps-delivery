import '../models/json.dart';
import '../models/delivery_order.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class OrdersController extends BaseController {
  OrdersController(this.app);
  final AppController app;
  List<DeliveryOrder>? orders;
  int type = 0;
  List<dynamic> locations = [];
  Future<bool> load({bool home = false, bool silent = false}) => run(() async {
    if (home) await app.prepareAvailability();
    final response = home ? await app.api.homepage(type) : await app.api.my();
    orders = rows(response['data'])
        .map((raw) {
          final order = DeliveryOrder(raw);
          if (order.status == 1 && app.assignedOrders.containsKey(order.id)) {
            return DeliveryOrder(app.assignedOrders[order.id]!);
          }
          if (order.status != 1) app.rememberOrder(raw);
          return order;
        })
        .where((order) => !home || order.status == 1 || order.active)
        .toList();
    locations = response['location'] is List
        ? List<dynamic>.from(response['location'])
        : [];
    if (home) {
      app.previews.clear();
      for (final order in orders!) {
        if (order.status == 1) app.previews[order.id] = order.json;
      }
    }
    await app.cache(response);
  }, silent: silent);
  Future<DeliveryOrder> accept(DeliveryOrder order) async {
    if (!app.online) {
      throw const ApiException('Conéctate para aceptar pedidos.');
    }
    if (!app.creditUsable) {
      throw const ApiException(
        'Tu crédito está bloqueado o agotado. Revisa tu billetera.',
      );
    }
    Json response;
    try {
      response = await app.api.accept(order.id);
    } on ApiException catch (error) {
      if (error.data['summary'] is Map) await app.cache(error.data);
      // A timeout/5xx can happen after the assignment committed. Read ownership
      // before retrying; never send a second accept or invent an active status.
      if (error.status != null && error.status! < 500) rethrow;
      try {
        final detail = await app.api.detail(order.id);
        final recovered = _orderFrom(detail);
        if (recovered == null ||
            recovered.id != order.id ||
            !recovered.active) {
          rethrow;
        }
        response = {'order': recovered.json};
      } catch (_) {
        throw error;
      }
    }
    await app.cache(response);
    var assigned = _orderFrom(response);
    if (assigned == null || assigned.id != order.id || !assigned.active) {
      final detail = await app.api.detail(order.id);
      await app.cache(detail);
      assigned = _orderFrom(detail);
    }
    if (assigned == null || assigned.id != order.id) {
      throw const ApiException(
        'No se pudo verificar el pedido. Actualiza la lista antes de continuar.',
      );
    }
    if (!assigned.active) {
      if (assigned.status == 2 || assigned.status >= 5) {
        app.rememberOrder(assigned.json);
        throw const ApiException(
          'Este pedido ya finalizó, fue cancelado o está en revisión. Revisa Mis pedidos.',
        );
      }
      throw const ApiException(
        'El pedido todavía no está asignado. Actualiza la lista y vuelve a intentarlo.',
      );
    }
    final confirmed = assigned;
    app.rememberOrder(confirmed.json);
    orders = orders
        ?.map((item) => item.id == confirmed.id ? confirmed : item)
        .toList();
    if (!disposed) notifyListeners();
    return confirmed;
  }

  DeliveryOrder? _orderFrom(Json response) {
    final data = object(response['data']);
    for (final candidate in [
      response['order'],
      data['order'],
      response['data'],
    ]) {
      final raw = object(candidate);
      if (present(raw['id'])) return DeliveryOrder(raw);
    }
    return null;
  }

  Future<void> decline(DeliveryOrder order) async {
    if (order.status == 1) {
      orders?.removeWhere((candidate) => candidate.id == order.id);
      notifyListeners();
      return;
    }
    await app.cache(await app.api.decline(order.id));
    app.forgetOrder(order.id);
  }
}

class OrderController extends BaseController {
  OrderController(this.app, this.id);
  final AppController app;
  final String id;
  DeliveryOrder? order;
  Future<bool> load({bool silent = false}) => run(() async {
    if (!app.assignedOrders.containsKey(id) && app.previews.containsKey(id)) {
      order = DeliveryOrder(app.previews[id]!);
      return;
    }
    final response = await app.api.detail(id);
    if (response['data'] is! Map || !present(object(response['data'])['id'])) {
      throw const ApiException('No encontramos este pedido.');
    }
    order = DeliveryOrder(object(response['data']));
    app.rememberOrder(order!.json);
    await app.cache(response);
  }, silent: silent);
  Future<void> _apply(
    Future<Json> operation, {
    required bool Function(DeliveryOrder) confirmed,
  }) async {
    try {
      final response = await operation;
      await app.cache(response);
      if (response['order'] is Map) {
        order = DeliveryOrder(object(response['order']));
      } else {
        final response = await app.api.detail(id);
        order = DeliveryOrder(object(response['data']));
      }
      if (order != null) app.rememberOrder(order!.json);
    } on ApiException catch (e) {
      if (e.data['summary'] is Map) await app.cache(e.data);
      if (e.data['order'] is Map) {
        order = DeliveryOrder(object(e.data['order']));
        app.rememberOrder(order!.json);
      }
      // A failed response does not prove that the server rejected the code.
      // Read the authoritative state without resending or consuming attempts.
      if (e.status == null || e.status! >= 500) {
        try {
          final detail = await app.api.detail(id);
          final raw = object(detail['data']);
          if (string(raw['id']) == id) {
            order = DeliveryOrder(raw);
            app.rememberOrder(raw);
            if (confirmed(order!)) {
              await app.cache(detail);
              return;
            }
          }
        } catch (_) {
          // Preserve the original error when confirmation is unavailable.
        }
      }
      rethrow;
    } finally {
      if (!disposed) notifyListeners();
    }
  }

  Future<void> pickup(String otp) async {
    if (order == null || order!.status != 3) {
      throw const ApiException(
        'Actualiza el pedido. El recojo ya no está pendiente.',
      );
    }
    if (!DeliveryOrder.validOtp(otp)) {
      throw const ApiException(
        'Ingresa los seis dígitos del código de recojo.',
      );
    }
    await _apply(
      app.api.pickup(id, DeliveryOrder.normalizeOtp(otp)),
      confirmed: (value) =>
          value.status == 4 && truth(value.json['pickup_otp_verified']),
    );
  }

  Future<void> start() async {
    if (order?.status == 4) return;
    if (order == null || order!.status != 3) {
      throw const ApiException(
        'El pedido ya no está pendiente de iniciar entrega.',
      );
    }
    if (order?.needsPickupOtp ?? true) {
      throw const ApiException('Primero valida el código de recojo.');
    }
    await _apply(
      app.api.startRide(id),
      confirmed: (value) => value.status == 4,
    );
  }

  Future<void> complete({
    required String method,
    required double paid,
    required String otp,
    required String note,
    required String decision,
  }) async {
    final current = order!;
    if (current.status != 4) {
      throw const ApiException('Primero inicia el viaje de entrega.');
    }
    final effectivePaid = (paid <= 0 && current.needsCollection)
        ? current.payable
        : paid;
    if (current.needsCollection && effectivePaid < current.payable) {
      throw const ApiException(
        'El monto recibido no puede ser menor al total a cobrar.',
      );
    }
    final cleanOtp = DeliveryOrder.normalizeOtp(otp);
    if (current.needsDeliveryOtp && !DeliveryOrder.validOtp(cleanOtp)) {
      throw const ApiException(
        'Ingresa los seis dígitos del código de entrega.',
      );
    }
    await _apply(
      app.api.complete({
        'order_id': id,
        'collection_method': method.trim().isEmpty ? 'cash' : method.trim(),
        'customer_paid_amount': effectivePaid,
        'change_return_amount': current.change(effectivePaid),
        'delivery_collection_note': note.trim(),
        'delivery_otp': cleanOtp.isNotEmpty ? cleanOtp : otp.trim(),
        if (current.needsCommission) 'decision': decision,
      }),
      confirmed: (value) => value.status == 5,
    );
  }
}
