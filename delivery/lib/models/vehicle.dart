import 'package:flutter/material.dart';

class RiderVehicle {
  const RiderVehicle(this.kind, this.label, this.icon);
  final String kind, label;
  final IconData icon;
  String get asset => 'assets/vehicles/$kind.svg';
  static RiderVehicle from(dynamic value) {
    final text = (value ?? '').toString().toLowerCase().trim();
    if (text == 'bike' ||
        ['bici', 'bicycle', 'cicla', 'cycling'].any(text.contains)) {
      return const RiderVehicle('bicycle', 'Bicicleta', Icons.pedal_bike);
    }
    if ([
      'auto',
      'car',
      'coche',
      'camion',
      'sedan',
      'taxi',
    ].any(text.contains)) {
      return const RiderVehicle('car', 'Auto', Icons.directions_car_rounded);
    }
    if (['moto', 'motorcycle', 'scooter'].any(text.contains)) {
      return const RiderVehicle('motorcycle', 'Moto', Icons.two_wheeler);
    }
    return const RiderVehicle(
      'unknown',
      'Vehículo sin registrar',
      Icons.delivery_dining,
    );
  }
}
