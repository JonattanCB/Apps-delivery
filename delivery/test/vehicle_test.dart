import 'package:flutter_test/flutter_test.dart';
import 'package:delivery_flutter_new/models/vehicle.dart';

void main() {
  test('La entrega usa el vehículo registrado y no inventa uno si falta', () {
    for (final name in ['Moto', 'motorcycle', 'Motocicleta']) {
      expect(RiderVehicle.from(name).kind, 'motorcycle');
    }
    for (final name in ['Auto', 'car', 'Coche']) {
      expect(RiderVehicle.from(name).kind, 'car');
    }
    for (final name in ['Bicicleta', 'bike', 'bicycle']) {
      expect(RiderVehicle.from(name).kind, 'bicycle');
    }
    expect(RiderVehicle.from(null).kind, 'unknown');
    expect(RiderVehicle.from('').label, 'Vehículo sin registrar');
  });
}
