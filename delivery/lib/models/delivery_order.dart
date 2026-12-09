import 'json.dart';

class DeliveryOrder {
  DeliveryOrder(this.json);
  final Json json;
  Json get customer => object(json['user']);
  Json get store => object(json['store_data']);
  String get id => string(json['id']);
  int get status {
    final explicit = json['st'] ?? json['order_status'];
    if (explicit != null) return number(explicit).toInt();
    final direct = double.tryParse(string(json['status']));
    return (direct ?? number(customer['status'])).toInt();
  }

  String get statusLabel =>
      const {
        0: 'Pendiente',
        1: 'Disponible',
        2: 'Cancelado',
        3: 'En recojo',
        4: 'En camino',
        5: 'Entregado',
        6: 'En revisión',
      }[status] ??
      string(json['status'], 'Pedido');
  String get storeName =>
      string(json['store'], string(store['name'], 'Tienda'));
  String get customerName =>
      string(customer['name'], string(json['name'], 'Cliente'));
  bool get active => status == 3 || status == 4;
  bool get cash => number(json['pay'] ?? json['payment']) == 1;
  String get paymentLabel =>
      const {
        1: 'Efectivo contra entrega',
        2: 'Tarjeta',
        3: 'Transferencia SPEI',
        4: 'Paynet',
      }[number(json['pay'] ?? json['payment']).toInt()] ??
      'Pago';
  double get cashCredit => cash ? number(customer['monto_comision_app']) : 0;
  String get scheduledFor => [
    customer['order_date'],
    customer['order_time'],
  ].where(present).join(' · ');
  double get payable => number(json['payable']);
  bool get needsPickupOtp =>
      status == 3 && cash && !truth(json['pickup_otp_verified']);
  static String normalizeOtp(String value) =>
      value.replaceAll(RegExp(r'\s+'), '');
  static bool validOtp(String value) =>
      RegExp(r'^\d{6}$').hasMatch(normalizeOtp(value));
  int get failedOtpAttempts => number(
    json[status == 3
        ? 'pickup_otp_failed_attempts'
        : 'delivery_otp_failed_attempts'],
  ).toInt().clamp(0, 3);
  bool get needsCollection => status == 4 && cash && payable > 0;
  bool get needsDeliveryOtp =>
      needsCollection && !truth(json['delivery_otp_verified']);
  bool get needsCommission =>
      needsCollection &&
      customer['estado_liquidacion'] == 'pendiente' &&
      number(customer['monto_comision_app']) > 0;
  double change(double paid) =>
      ((paid - payable).clamp(0, double.infinity) * 100).round() / 100;
  static double lineTotal(Json item) =>
      number(item['price']) * number(item['qty'] ?? 1) +
      rows(item['addon']).fold<double>(
        0,
        (total, addon) =>
            total + number(addon['price']) * number(addon['qty'] ?? 1),
      );
  double get subtotal => rows(json['items']).isEmpty
      ? number(customer['subtotal_productos'])
      : rows(json['items'])
            .fold<double>(0, (total, item) => total + lineTotal(item));
  double get earning =>
      (number(
            customer['costo_delivery'] ??
                customer['d_charges'] ??
                object(json['d_fee'])['amount'],
          ) *
          .92) +
      number(customer['tip']);
}
