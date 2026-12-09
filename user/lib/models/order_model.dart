import 'json_value.dart';

String orderStatus(dynamic value) {
  final key = string(value).toLowerCase().trim().replaceAll('_', ' ');
  return const {
        'order placed': 'Pedido realizado',
        'order placed successfully': 'Pedido realizado',
        'confirmed': 'Pedido confirmado',
        'order confirmed': 'Pedido confirmado',
        'in progress': 'En preparación',
        'dispatched': 'En camino',
        'delivery partner assigned': 'Repartidor asignado',
        'order picked up': 'Pedido recogido',
        'on the way': 'En camino',
        'delivered': 'Entregado',
        'cancelled': 'Cancelado',
        'canceled': 'Cancelado',
        'pending': 'Pendiente',
      }[key] ??
      string(value, 'Pedido');
}

String paymentStatus(dynamic value) =>
    const {
      'in progress': 'En proceso',
      'pending': 'Pendiente',
      'completed': 'Completado',
      'paid': 'Pagado',
      'failed': 'Fallido',
      'cancelled': 'Cancelado',
      'canceled': 'Cancelado',
      'expired': 'Expirado',
    }[string(value).toLowerCase().replaceAll('_', ' ')] ??
    string(value, 'Pendiente');
const paymentLabels = {
  '1': 'Efectivo contra entrega',
  '2': 'Tarjeta de crédito/débito',
  '3': 'Transferencia bancaria (SPEI)',
  '4': 'Pago en efectivo (Paynet)',
};

Uri? bankVerificationUri(dynamic url, dynamic status) {
  if (![
    '',
    'in_progress',
    'pending',
    'charge_pending',
  ].contains(string(status).toLowerCase())) {
    return null;
  }
  final uri = Uri.tryParse(string(url));
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}
