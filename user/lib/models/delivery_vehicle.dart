import 'package:flutter/material.dart';

class DeliveryVehicle {
  const DeliveryVehicle(this.kind, this.label, this.icon);
  final String kind, label;
  final IconData icon;
  String get asset => 'assets/vehicles/$kind.svg';
  static DeliveryVehicle from(dynamic value) {
    final text = (value ?? '').toString().toLowerCase().trim();
    if (text == 'bike' ||
        ['bici', 'bicycle', 'cicla', 'cycling'].any(text.contains)) {
      return const DeliveryVehicle('bicycle', 'Bicicleta', Icons.pedal_bike);
    }
    if ([
      'auto',
      'car',
      'coche',
      'camion',
      'sedan',
      'taxi',
    ].any(text.contains)) {
      return const DeliveryVehicle('car', 'Auto', Icons.directions_car_rounded);
    }
    if (['moto', 'motorcycle', 'scooter'].any(text.contains)) {
      return const DeliveryVehicle('motorcycle', 'Moto', Icons.two_wheeler);
    }
    return const DeliveryVehicle(
      'unknown',
      'Vehículo sin registrar',
      Icons.delivery_dining,
    );
  }
}
