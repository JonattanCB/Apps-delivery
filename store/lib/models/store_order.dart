import 'json.dart';

class StoreOrder {
  StoreOrder(this.data);
  final Json data;
  String get id => string(data['id']);
  int get status => number(data['status']).toInt();
  String get customer => string(data['name'], 'Cliente');
  String get phone => string(data['phone']);
  String get address => string(data['address']);
  String get currency => string(data['currency']);
  double get total => number(data['total']);
  List<Json> get items => rows(data['items']);
  bool get cashDelivery => number(data['pay']) == 1 && number(data['otp']) == 1;
  bool get customerPickup => number(data['otp']) == 2;
  bool get canCompletePickup => status == 1 && customerPickup;
  bool get pickupVerified =>
      truth(data['pickup_otp_verified']) ||
      present(data['pickup_otp_verified_at']);
  String get pickupCode => string(data['pickup_otp']);
  bool get showPickupCode =>
      cashDelivery &&
      !pickupVerified &&
      pickupCode.isNotEmpty &&
      [1, 3].contains(status);
  bool get terminal => [2, 5, 6].contains(status);
  static const statuses = {
    0: 'Nuevo',
    1: 'Confirmado',
    2: 'Cancelado',
    3: 'Asignado',
    4: 'En camino',
    5: 'Completado',
    6: 'En revisión',
  };
  String get label => statuses[status] ?? 'Pendiente';
  String get payment => switch (number(data['pay'])) {
    1 => 'Efectivo',
    2 => 'Tarjeta Openpay',
    3 => 'Transferencia SPEI',
    4 => 'Paynet',
    _ => 'Sin método indicado',
  };
  String get delivery => switch (number(data['otp'])) {
    1 => 'A domicilio',
    2 => 'Recoger en tienda',
    _ => 'Sin modalidad indicada',
  };
  String get gatewayStatus {
    final value = string(data['payment_gateway_status']).trim();
    return const {
          'completed': 'Completado',
          'in_progress': 'En proceso',
          'charge_pending': 'Pendiente de pago',
          'pending': 'Pendiente',
          'failed': 'Fallido',
          'cancelled': 'Cancelado',
          'refunded': 'Reembolsado',
        }[value.toLowerCase()] ??
        value;
  }
}
