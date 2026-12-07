import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/delivery_order.dart';
import '../models/navigation_route.dart';
import '../models/vehicle.dart';
import '../services/routes_service.dart';
import 'app_controller.dart';

enum NavigationTarget { pickup, delivery }

class DeliveryNavigationController extends ChangeNotifier {
  DeliveryNavigationController(this.app, {RoutesService? routes})
    : routes = routes ?? RoutesService(app.config) {
    position = NavigationPoint.parse(
      app.session.get('current_lat'),
      app.session.get('current_lng'),
    );
  }
  final AppController app;
  final RoutesService routes;
  DeliveryOrder? order;
  String? _autoStartedOrderId;
  bool _locationFailed = false;
  NavigationPoint? position;
  NavigationRoute? route;
  NavigationTarget target = NavigationTarget.pickup;
  StreamSubscription<Position>? _stream;
  bool focusDestination = false, waitingForLocation = false;
  bool active = false, follow = false, loading = false, _disposed = false;
  String? error;
  int step = 0, cameraRequest = 0, _generation = 0;
  double bearing = 0;
  DateTime? _computedAt;
  NavigationPoint? get pickup => NavigationPoint.parse(
    order?.json['slat'] ?? order?.store['lat'],
    order?.json['slng'] ?? order?.store['lng'],
  );
  NavigationPoint? get delivery =>
      NavigationPoint.parse(order?.customer['lat'], order?.customer['lng']);
  NavigationPoint? get destination =>
      target == NavigationTarget.pickup ? pickup : delivery;
  String get targetLabel => target == NavigationTarget.pickup
      ? 'Punto de recojo'
      : 'Destino de entrega';
  String get instruction => route != null && route!.steps.isNotEmpty
      ? route!.steps[step.clamp(0, route!.steps.length - 1)].instruction
      : targetLabel;
  void updateOrder(DeliveryOrder value, {bool autoStart = false}) {
    final oldPickup = pickup, oldDelivery = delivery;
    final wasActive = order?.active ?? false;
    final previous = order;
    order = value;
    final changed =
        previous?.id != value.id ||
        previous?.status != value.status ||
        oldPickup != pickup ||
        oldDelivery != delivery;
    if (wasActive && !value.active) stop();
    if (changed) {
      _generation++;
      route = null;
      error = null;
      loading = false;
      target = value.status == 3 || value.status == 1
          ? NavigationTarget.pickup
          : NavigationTarget.delivery;
      cameraRequest++;
    }
    if (autoStart && value.active && _autoStartedOrderId != value.id) {
      _autoStartedOrderId = value.id;
      start();
    } else if (active && changed) {
      unawaited(recalculate());
    }
    _notify();
  }

  void select(NavigationTarget value) {
    if (target != value) {
      _generation++;
      target = value;
      route = null;
      error = null;
      loading = false;
      step = 0;
    }
    focusDestination = true;
    cameraRequest++;
    if (active) unawaited(recalculate());
    _notify();
  }

  void start() {
    active = true;
    follow = true;
    focusDestination = false;
    cameraRequest++;
    _watch();
    unawaited(recalculate());
    _notify();
  }

  void stop() {
    active = false;
    follow = false;
    _stream?.cancel();
    _stream = null;
    _notify();
  }

  void pauseFollow() {
    if (follow) {
      follow = false;
      _notify();
    }
  }

  void resumeFollow() {
    follow = true;
    focusDestination = false;
    cameraRequest++;
    _notify();
  }

  void overview() {
    follow = false;
    focusDestination = false;
    cameraRequest++;
    _notify();
  }

  void setForeground(bool value) {
    if (!value) {
      _stream?.cancel();
      _stream = null;
    } else if (active) {
      _watch();
      if (route == null && !loading) unawaited(recalculate());
    }
  }

  void _watch() {
    if (_stream != null) return;
    _stream = app.location.watch().listen(
      (value) {
        if (_disposed) return;
        position = NavigationPoint.parse(value.latitude, value.longitude);
        if (_locationFailed) {
          _locationFailed = false;
          error = null;
        }
        if (value.heading.isFinite && value.heading >= 0) {
          bearing = value.heading;
        }
        final current = position;
        if (current != null && route != null) {
          while (step < route!.steps.length - 1) {
            final end = route!.steps[step].end;
            if (end == null || _distance(current, end) > 25) break;
            step++;
          }
          if (_computedAt != null &&
              DateTime.now().difference(_computedAt!).inSeconds >= 30 &&
              route!.points.every((p) => _distance(current, p) > 60)) {
            unawaited(recalculate());
          }
        } else if (!loading &&
            current != null &&
            (error == null || waitingForLocation)) {
          unawaited(recalculate());
        }
        _notify();
      },
      onError: (Object _) {
        _locationFailed = true;
        error = 'No se pudo actualizar tu ubicación. Revisa el GPS del dispositivo.';
        _notify();
      },
    );
  }

  double _distance(NavigationPoint a, NavigationPoint b) =>
      Geolocator.distanceBetween(
        a.latitude,
        a.longitude,
        b.latitude,
        b.longitude,
      );
  Future<void> recalculate() async {
    if (loading || _disposed) return;
    final origin = position, end = destination;
    waitingForLocation = origin == null;
    if (origin == null || end == null) {
      error = end == null
          ? 'Este pedido no incluye las coordenadas del destino.'
          : 'Esperando tu ubicación para calcular el recorrido.';
      _notify();
      return;
    }
    loading = true;
    error = null;
    _notify();
    final generation = _generation;
    try {
      final computed = await routes.compute(
        origin,
        end,
        bicycle: RiderVehicle.from(app.user['v_type']).kind == 'bicycle',
      );
      if (_disposed || generation != _generation) return;
      route = computed;
      step = 0;
      _computedAt = DateTime.now();
      cameraRequest++;
    } catch (e) {
      if (!_disposed && generation == _generation) error = e.toString();
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _stream?.cancel();
    routes.dispose();
    super.dispose();
  }
}
