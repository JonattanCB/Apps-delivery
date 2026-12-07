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
  String get label =>
      const {
        0: 'Nuevo',
        1: 'Confirmado',
        2: 'Cancelado',
        3: 'Asignado',
        4: 'En camino',
        5: 'Completado',
        6: 'En revisión',
      }[status] ??
      'Pendiente';
  String get payment => number(data['pay']) == 1 ? 'Efectivo' : 'Pago en línea';
  String get delivery =>
      number(data['otp']) == 1 ? 'A domicilio' : 'Recoger en tienda';
}
