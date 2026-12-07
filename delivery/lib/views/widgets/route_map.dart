import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../../app/app_scope.dart';
import '../../controllers/navigation_controller.dart';
import '../../models/delivery_order.dart';
import '../../models/json.dart';
import '../../models/navigation_route.dart';
import '../../models/vehicle.dart';
import 'ui.dart';

class RouteMap extends StatefulWidget {
  const RouteMap(
    this.order, {
    super.key,
    this.height = 280,
    this.navigation,
    this.fullScreen = false,
    this.bottomInset = 0,
  });
  final DeliveryOrder order;
  final double height, bottomInset;
  final DeliveryNavigationController? navigation;
  final bool fullScreen;
  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  NavigationRoute? _geometrySource;
  List<LatLng> _routePoints = const [];
  static final Map<String, BitmapDescriptor> _icons = {};
  GoogleMapController? controller;
  BitmapDescriptor? vehicleMarker;
  BitmapDescriptor? storeMarker;
  BitmapDescriptor? customerMarker;
  String? vehicleKind;
  int _cameraRevision = -1;
  NavigationPoint? _cameraPosition;
  @override
  void didUpdateWidget(RouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nav = widget.navigation;
    if (nav == null) return;
    if (nav.cameraRequest != _cameraRevision ||
        (nav.follow && nav.route != null && nav.position != _cameraPosition)) {
      _cameraRevision = nav.cameraRequest;
      _cameraPosition = nav.position;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _moveCamera();
      });
    }
  }

  Future<void> _moveCamera() async {
    final map = controller;
    if (map == null) return;
    final nav = widget.navigation;
    try {
      if (nav != null && nav.focusDestination && nav.destination != null) {
        final p = nav.destination!;
        await map.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(p.latitude, p.longitude), 16),
        );
        return;
      }
      if (nav != null &&
          nav.follow &&
          nav.route != null &&
          nav.position != null) {
        final p = nav.position!;
        await map.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(p.latitude, p.longitude),
              zoom: 17.5,
              tilt: 40,
              bearing: nav.bearing,
            ),
          ),
        );
        return;
      }
      final app = AppScope.read(context), order = widget.order;
      final points =
          nav?.route?.points
              .map((p) => LatLng(p.latitude, p.longitude))
              .toList() ??
          <LatLng>[
            ?point(
              order.json['slat'] ?? order.store['lat'],
              order.json['slng'] ?? order.store['lng'],
            ),
            ?point(order.customer['lat'], order.customer['lng']),
          ];
      if (points.isEmpty) return;
      if (points.length == 1 || points.toSet().length == 1) {
        await map.animateCamera(CameraUpdate.newLatLngZoom(points.first, 15));
        return;
      }
      final position = point(
        app.session.get('current_lat'),
        app.session.get('current_lng'),
      );
      if (nav?.route == null &&
          position != null &&
          points.any(
            (p) =>
                Geolocator.distanceBetween(
                  p.latitude,
                  p.longitude,
                  position.latitude,
                  position.longitude,
                ) <
                50000,
          )) {
        points.add(position);
      }
      var minLat = points.first.latitude,
          maxLat = minLat,
          minLng = points.first.longitude,
          maxLng = minLng;
      for (final p in points.skip(1)) {
        if (p.latitude < minLat) minLat = p.latitude;
        if (p.latitude > maxLat) maxLat = p.latitude;
        if (p.longitude < minLng) minLng = p.longitude;
        if (p.longitude > maxLng) maxLng = p.longitude;
      }
      await map.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat - .0002, minLng - .0002),
            northeast: LatLng(maxLat + .0002, maxLng + .0002),
          ),
          40,
        ),
      );
    } catch (_) {
      /* The platform map can detach while a camera animation is pending. */
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final vehicle = RiderVehicle.from(AppScope.of(context).user['v_type']);
    if (vehicleKind == vehicle.kind && storeMarker != null) {
      return;
    }
    vehicleKind = vehicle.kind;
    _loadCustomMarkers(vehicle);
  }

  Future<void> _loadCustomMarkers(RiderVehicle vehicle) async {
    try {
      if (_icons.containsKey('v4_store')) {
        storeMarker = _icons['v4_store'];
      } else {
        final icon = await _createPinMarker(
          icon: Icons.storefront_rounded,
          pinColor: const Color(0xFF00A859),
        );
        _icons['v4_store'] = icon;
        storeMarker = icon;
      }

      if (_icons.containsKey('v4_customer')) {
        customerMarker = _icons['v4_customer'];
      } else {
        final icon = await _createPinMarker(
          icon: Icons.home_rounded,
          pinColor: const Color(0xFFE53935),
        );
        _icons['v4_customer'] = icon;
        customerMarker = icon;
      }

      final vehicleKey = 'v4_rider_${vehicle.kind}';
      if (_icons.containsKey(vehicleKey)) {
        vehicleMarker = _icons[vehicleKey];
      } else {
        final icon = await _createDriverMarker(
          icon: vehicle.icon,
          badgeColor: const Color(0xFF1E293B),
        );
        _icons[vehicleKey] = icon;
        vehicleMarker = icon;
      }

      if (mounted) {
        setState(() {});
      }
    } catch (_) {
      // Ignora en entornos sin rasterización gráfica directa (p. ej. tests)
    }
  }

  static Future<BitmapDescriptor> _createPinMarker({
    required IconData icon,
    required Color pinColor,
  }) async {
    const width = 110.0;
    const height = 126.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    const center = Offset(55, 46);
    const radius = 32.0;

    // 1. Sombra suave bajo la punta del pin
    final shadowPaint = Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(55, 112), width: 20, height: 6),
      shadowPaint,
    );

    // 2. Punta triangular del pin (detrás del círculo para que el círculo nunca se corte)
    final pointerPath = Path()
      ..moveTo(55 - 9, 46 + 24)
      ..lineTo(55, 110)
      ..lineTo(55 + 9, 46 + 24)
      ..close();

    final pointerBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(pointerPath, pointerBorderPaint);

    final pointerFillPaint = Paint()
      ..color = pinColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(pointerPath, pointerFillPaint);

    // 3. Círculo exterior blanco completo (100% redondo sin ningún corte)
    canvas.drawCircle(center, radius + 3.5, Paint()..color = Colors.white);

    // 4. Círculo principal de color
    canvas.drawCircle(center, radius, Paint()..color = pinColor);

    // 5. Disco interior blanco para máxima legibilidad del icono
    canvas.drawCircle(center, radius - 6.5, Paint()..color = Colors.white);

    // 6. Icono centrado en el disco interior (más grande y claro)
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 30,
          color: pinColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      Offset(center.dx - (painter.width / 2), center.dy - (painter.height / 2)),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    painter.dispose();

    if (bytes == null) {
      return BitmapDescriptor.defaultMarker;
    }
    return BitmapDescriptor.bytes(
      bytes.buffer.asUint8List(),
      width: width / 2, // 55
      height: height / 2, // 63
    );
  }

  static Future<BitmapDescriptor> _createDriverMarker({
    required IconData icon,
    required Color badgeColor,
  }) async {
    const size = 100.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const center = Offset(size / 2, size / 2); // (50, 50)

    // 1. Halo verde suave exterior
    final glowPaint = Paint()
      ..color = const Color(0xFF00C060).withValues(alpha: 0.30)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 46, glowPaint);

    // 2. Anillo blanco completo
    canvas.drawCircle(center, 39, Paint()..color = Colors.white);

    // 3. Cuerpo del círculo oscuro
    canvas.drawCircle(center, 34, Paint()..color = badgeColor);

    // 4. Icono del vehículo blanco en el centro (más grande y legible)
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 30,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      Offset(center.dx - (painter.width / 2), center.dy - (painter.height / 2)),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    painter.dispose();

    if (bytes == null) {
      return BitmapDescriptor.defaultMarker;
    }
    return BitmapDescriptor.bytes(
      bytes.buffer.asUint8List(),
      width: size / 2, // 50
      height: size / 2, // 50
    );
  }

  LatLng? point(dynamic lat, dynamic lng) {
    final y = double.tryParse(string(lat)), x = double.tryParse(string(lng));
    if (y == null ||
        x == null ||
        !y.isFinite ||
        !x.isFinite ||
        y.abs() > 90 ||
        x.abs() > 180 ||
        (y == 0 && x == 0)) {
      return null;
    }
    return LatLng(y, x);
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context),
        order = widget.order,
        nav = widget.navigation;
    final start = point(
      order.json['slat'] ?? order.store['lat'],
      order.json['slng'] ?? order.store['lng'],
    );
    final end = point(order.customer['lat'], order.customer['lng']);
    final current = nav?.position;
    final position = current == null
        ? point(app.session.get('current_lat'), app.session.get('current_lng'))
        : LatLng(current.latitude, current.longitude);
    final selected = nav?.destination;
    final target = selected == null
        ? (order.status == 1 || order.status == 3 ? start : end)
        : LatLng(selected.latitude, selected.longitude);
    final key = app.config.get('GOOGLE_MAPS_API_KEY');
    final vehicle = RiderVehicle.from(app.user['v_type']);
    final showMap =
        key.isNotEmpty &&
        !key.startsWith('TU_') &&
        (start != null || end != null);
    if (!identical(_geometrySource, nav?.route)) {
      _geometrySource = nav?.route;
      _routePoints =
          nav?.route?.points
              .map((p) => LatLng(p.latitude, p.longitude))
              .toList() ??
          const [];
    }
    List<LatLng> visiblePoints = _routePoints;
    if (nav?.route != null && position != null && _routePoints.length >= 2) {
      int closestIdx = 0;
      double minD = double.infinity;
      for (int i = 0; i < _routePoints.length; i++) {
        final d = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          _routePoints[i].latitude,
          _routePoints[i].longitude,
        );
        if (d < minD) {
          minD = d;
          closestIdx = i;
        }
      }
      if (minD <= 100 && closestIdx < _routePoints.length) {
        visiblePoints = [position, ..._routePoints.sublist(closestIdx)];
      } else {
        visiblePoints = [position, ..._routePoints];
      }
    }
    final bottom = widget.bottomInset + 16;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.fullScreen ? 0 : 24),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (showMap)
              Listener(
                onPointerDown: (_) => nav?.pauseFollow(),
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: target ?? start ?? end!,
                    zoom: 14,
                  ),
                  padding: EdgeInsets.only(
                    top: (nav?.active == true ? 100.0 : 30.0).clamp(
                      0,
                      (widget.height - widget.bottomInset).clamp(
                            0,
                            widget.height,
                          ) *
                          .3,
                    ),
                    bottom: widget.bottomInset,
                  ),
                  mapToolbarEnabled: false,
                  zoomControlsEnabled: false,
                  compassEnabled: true,
                  markers: {
                    if (start != null)
                      Marker(
                        markerId: const MarkerId('store'),
                        position: start,
                        anchor: const Offset(0.5, 0.873),
                        infoWindow: InfoWindow(
                          title: 'Tienda · ${order.storeName}',
                          snippet: string(order.store['address']),
                        ),
                        icon:
                            storeMarker ??
                            BitmapDescriptor.defaultMarkerWithHue(
                              BitmapDescriptor.hueGreen,
                            ),
                      ),
                    if (end != null)
                      Marker(
                        markerId: const MarkerId('customer'),
                        position: end,
                        anchor: const Offset(0.5, 0.873),
                        infoWindow: InfoWindow(
                          title:
                              'Cliente · ${order.customerName.isNotEmpty ? order.customerName : 'Punto de entrega'}',
                          snippet: string(order.customer['address']),
                        ),
                        icon:
                            customerMarker ??
                            BitmapDescriptor.defaultMarkerWithHue(
                              BitmapDescriptor.hueRed,
                            ),
                      ),
                    if (position != null)
                      Marker(
                        markerId: const MarkerId('rider'),
                        position: position,
                        anchor: const Offset(.5, .5),
                        zIndexInt: 2,
                        infoWindow: InfoWindow(
                          title: 'Tu ubicación · ${vehicle.label}',
                        ),
                        icon:
                            vehicleMarker ??
                            BitmapDescriptor.defaultMarkerWithHue(
                              BitmapDescriptor.hueCyan,
                            ),
                      ),
                  },
                  polylines: {
                    if (nav?.route != null)
                      Polyline(
                        polylineId: const PolylineId('navigation-route-border'),
                        points: visiblePoints,
                        color: Colors.white,
                        width: 10,
                        zIndex: 1,
                        startCap: Cap.roundCap,
                        endCap: Cap.roundCap,
                      ),
                    if (nav?.route != null)
                      Polyline(
                        polylineId: const PolylineId('navigation-route'),
                        points: visiblePoints,
                        color: primary,
                        width: 6,
                        zIndex: 2,
                        startCap: Cap.roundCap,
                        endCap: Cap.roundCap,
                      ),
                    if (nav?.route == null &&
                        position != null &&
                        target != null)
                      Polyline(
                        polylineId: const PolylineId('navigation-route-direct'),
                        points: [position, target],
                        color: primary,
                        width: 4,
                        patterns: [PatternItem.dash(15), PatternItem.gap(10)],
                        zIndex: 1,
                      ),
                  },
                  onMapCreated: (map) {
                    controller = map;
                    _moveCamera();
                  },
                ),
              )
            else
              Container(
                color: const Color(0xFFF0F4EF),
                padding: EdgeInsets.fromLTRB(26, 36, 26, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          size: 31,
                          color: muted,
                        ),
                        const SizedBox(width: 20),
                        Icon(vehicle.icon, size: 52, color: primary),
                        const SizedBox(width: 20),
                        const Icon(
                          Icons.location_on_outlined,
                          size: 31,
                          color: muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Puntos de tu entrega',
                      style: TextStyle(
                        color: dark,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Desliza el panel para revisar los lugares y los detalles.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 12, height: 1.5),
                    ),
                  ],
                ),
              ),
            if (nav?.active != true)
              Positioned(
                top: 14,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    nav?.targetLabel ?? 'Puntos del pedido',
                    style: const TextStyle(
                      color: dark,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            if (nav != null && position != null)
              Positioned(
                bottom: bottom,
                right: 16,
                child: FloatingActionButton.small(
                  heroTag: null,
                  tooltip: 'Centrar mi ubicación',
                  backgroundColor: Colors.white,
                  foregroundColor: primary,
                  onPressed: () {
                    if (nav.route != null) {
                      nav.resumeFollow();
                    } else {
                      controller?.animateCamera(
                        CameraUpdate.newLatLngZoom(position, 16),
                      );
                    }
                  },
                  child: Icon(
                    nav.follow ? Icons.gps_fixed : Icons.my_location_outlined,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
