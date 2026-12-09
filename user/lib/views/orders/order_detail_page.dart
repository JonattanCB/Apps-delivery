import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/delivery_vehicle.dart';
import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class OrderTrackingPoints {
  const OrderTrackingPoints({
    this.driver,
    this.store,
    required this.destination,
  });

  final LatLng? driver;
  final LatLng? store;
  final LatLng destination;

  LatLng get origin => driver ?? store ?? destination;
}

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.id});
  final String id;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> with PageActions {
  @override
  void didPopNext() {
    load();
  }

  Json? order;
  Timer? refresh;
  GoogleMapController? map;
  String mapSignature = '';
  final sheetController = DraggableScrollableController();
  double sheetExtent = 0.32;
  List<LatLng> _routePoints = const [];
  String _routeSignature = '';

  static final Map<String, BitmapDescriptor> _customIconCache = {};
  BitmapDescriptor? _storeMarkerIcon;
  BitmapDescriptor? _homeMarkerIcon;
  BitmapDescriptor? _driverMarkerIcon;
  String _cachedVehicleKind = '';

  @override
  void initState() {
    super.initState();
    app.orderUpdates.addListener(pushReceived);
    sheetController.addListener(_onSheetChanged);
    _loadCustomIcons('scooter', Icons.two_wheeler_rounded);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      load();
      refresh = Timer.periodic(const Duration(seconds: 8), (_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          load(background: true);
        }
      });
    });
  }

  void _onSheetChanged() {
    if (!mounted) return;
    final current = sheetController.size;
    if ((current - sheetExtent).abs() > 0.02) {
      setState(() {
        sheetExtent = current;
      });
    }
  }

  @override
  void dispose() {
    app.orderUpdates.removeListener(pushReceived);
    sheetController.removeListener(_onSheetChanged);
    sheetController.dispose();
    refresh?.cancel();
    map?.dispose();
    super.dispose();
  }

  Future<void> _loadCustomIcons(
    String vehicleKind,
    IconData vehicleIcon,
  ) async {
    try {
      if (_customIconCache.containsKey('v4_store')) {
        _storeMarkerIcon = _customIconCache['v4_store'];
      } else {
        final icon = await _createPinMarker(
          icon: Icons.storefront_rounded,
          pinColor: const Color(0xFF00A859),
        );
        _customIconCache['v4_store'] = icon;
        _storeMarkerIcon = icon;
      }

      if (_customIconCache.containsKey('v4_home')) {
        _homeMarkerIcon = _customIconCache['v4_home'];
      } else {
        final icon = await _createPinMarker(
          icon: Icons.home_rounded,
          pinColor: const Color(0xFFE53935),
        );
        _customIconCache['v4_home'] = icon;
        _homeMarkerIcon = icon;
      }

      final driverKey = 'v4_driver_$vehicleKind';
      if (_customIconCache.containsKey(driverKey)) {
        _driverMarkerIcon = _customIconCache[driverKey];
      } else {
        final icon = await _createDriverMarker(
          icon: vehicleIcon,
          badgeColor: const Color(0xFF1E293B),
        );
        _customIconCache[driverKey] = icon;
        _driverMarkerIcon = icon;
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

    // 6. Icono centrado en el disco interior (tamaño grande para máxima claridad)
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

  void pushReceived() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) load();
  }

  Future<void> load({bool background = false}) => perform(() async {
    final response = await app.orders.orderDetail(widget.id);
    order = object(response['data']);
    if (['2', '5'].contains(string(order!['st']))) refresh?.cancel();
    final vehicle = DeliveryVehicle.from(order?['dboy_vehicle']);
    if (_cachedVehicleKind != vehicle.kind) {
      _cachedVehicleKind = vehicle.kind;
      _loadCustomIcons(vehicle.kind, vehicle.icon);
    }
    _updateRoute();
    if (map != null) await fitMap();
  }, silent: background);

  OrderTrackingPoints? get trackingPoints {
    final o = order;
    if (o == null) return null;
    final detail = object(o['order']);

    final dLat = detail['lat'] ?? o['lat_dest'];
    final dLng = detail['lng'] ?? o['lng_dest'];
    if (!present(dLat) || !present(dLng)) return null;
    final dest = LatLng(number(dLat), number(dLng));

    final sLat = detail['slat'] ?? o['slat'];
    final sLng = detail['slng'] ?? o['slng'];
    final store = (present(sLat) && present(sLng))
        ? LatLng(number(sLat), number(sLng))
        : null;

    final isDriver =
        number(o['st']) >= 3 && present(o['lat']) && present(o['lng']);
    final driver = isDriver ? LatLng(number(o['lat']), number(o['lng'])) : null;

    if (store == null && driver == null) return null;

    return OrderTrackingPoints(driver: driver, store: store, destination: dest);
  }

  (LatLng, LatLng)? get points {
    final tp = trackingPoints;
    if (tp == null) return null;
    return (tp.origin, tp.destination);
  }

  Future<void> _updateRoute() async {
    final tp = trackingPoints;
    if (tp == null) return;
    final sig =
        '${tp.origin.latitude.toStringAsFixed(4)},${tp.origin.longitude.toStringAsFixed(4)}->${tp.destination.latitude.toStringAsFixed(4)},${tp.destination.longitude.toStringAsFixed(4)}';
    if (_routeSignature == sig && _routePoints.isNotEmpty) return;
    _routeSignature = sig;
    final route = await app.location.maps.computeRoute(
      tp.origin,
      tp.destination,
    );
    if (mounted) {
      setState(() {
        _routePoints = route;
      });
    }
  }

  Future<void> fitMap({bool force = false}) async {
    final tp = trackingPoints;
    final controller = map;
    if (tp == null || controller == null) return;

    final pointsToFit = <LatLng>[
      if (tp.driver != null) tp.driver!,
      if (tp.store != null) tp.store!,
      tp.destination,
    ];
    if (pointsToFit.isEmpty) return;

    final signature = pointsToFit
        .map(
          (p) =>
              '${p.latitude.toStringAsFixed(4)},${p.longitude.toStringAsFixed(4)}',
        )
        .join('|');
    if (!force && mapSignature == signature) return;
    mapSignature = signature;

    if (pointsToFit.length == 1) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(pointsToFit.first, 16),
      );
      return;
    }

    var minLat = pointsToFit.first.latitude, maxLat = minLat;
    var minLng = pointsToFit.first.longitude, maxLng = minLng;
    for (final p in pointsToFit.skip(1)) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    final latDelta = (maxLat - minLat).abs();
    final lngDelta = (maxLng - minLng).abs();
    final padLat = latDelta < 0.002 ? 0.002 : latDelta * 0.18;
    final padLng = lngDelta < 0.002 ? 0.002 : lngDelta * 0.18;

    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat - padLat, minLng - padLng),
            northeast: LatLng(maxLat + padLat, maxLng + padLng),
          ),
          50,
        ),
      );
    } catch (_) {
      // Ignore if map unmounted
    }
  }

  void toggleSheet() {
    final target = sheetExtent < 0.35 ? 0.60 : 0.16;
    if (sheetController.isAttached) {
      sheetController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Set<Marker> _buildMarkers(OrderTrackingPoints tp, Json o, Json detail) {
    final markers = <Marker>{};

    // 1. Domicilio del cliente: Pin con icono de casa
    markers.add(
      Marker(
        markerId: const MarkerId('destination'),
        position: tp.destination,
        anchor: const Offset(0.5, 0.873),
        infoWindow: InfoWindow(
          title: 'Tu domicilio',
          snippet: string(detail['address'], 'Punto de entrega'),
        ),
        icon:
            _homeMarkerIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    );

    // 2. Tienda: Pin con icono de comercio/tienda
    if (tp.store != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('store'),
          position: tp.store!,
          anchor: const Offset(0.5, 0.873),
          infoWindow: InfoWindow(
            title: 'Tienda: ${string(o['store'])}',
            snippet: 'Punto de preparación',
          ),
          icon:
              _storeMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
      );
    }

    // 3. Repartidor: Insignia con icono del vehículo en movimiento
    if (tp.driver != null) {
      final driverName = string(o['dboy'], 'Repartidor');
      final vehicle = DeliveryVehicle.from(o['dboy_vehicle']);
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: tp.driver!,
          anchor: const Offset(0.5, 0.5),
          zIndexInt: 2,
          infoWindow: InfoWindow(
            title: 'Repartidor: $driverName',
            snippet: 'Vehículo: ${vehicle.label}',
          ),
          icon:
              _driverMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> _buildPolylines(OrderTrackingPoints tp) {
    final pts = _routePoints.isNotEmpty
        ? _routePoints
        : [tp.origin, tp.destination];
    return {
      Polyline(
        polylineId: const PolylineId('tracking_route'),
        points: pts,
        color: brandPrimary,
        width: 5,
        geodesic: true,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final o = order ?? {}, meta = object(order?['payment_meta']);
    final detail = object(o['order']);
    final tp = trackingPoints;
    final isCompleted = ['2', '5'].contains(string(o['st']));

    if (order == null) {
      return AppPage(
        title: 'Detalle del pedido',
        nav: false,
        child: busy
            ? const Center(child: CircularProgressIndicator())
            : LoadError(error ?? 'No se pudo actualizar el pedido.', load),
      );
    }

    if (isCompleted || tp == null) {
      return _buildCompletedReceiptView(context, o, meta, detail);
    }

    return _buildActiveTrackingMapView(context, o, meta, detail, tp);
  }

  Widget _buildActiveTrackingMapView(
    BuildContext context,
    Json o,
    Json meta,
    Json detail,
    OrderTrackingPoints tp,
  ) {
    final bank = string(o['payment']) == '2'
        ? bankVerificationUri(meta['redirect_url'], o['payment_gateway_status'])
        : null;
    final paynet = string(o['payment']) == '4';
    final instructions =
        o['payment_gateway'] == 'openpay' &&
        ['3', '4'].contains(string(o['payment']));
    final st = string(o['st']);
    final hasDriver = present(o['dboy']);
    final vehicle = DeliveryVehicle.from(o['dboy_vehicle']);
    final driverPhone = string(o['dboy_phone'])
        .replaceAll(RegExp(r'[^\d+]'), '');

    final statusTitle = switch (st) {
      '4' => '¡Tu pedido va en camino a tu domicilio!',
      '3' => 'Repartidor asignado · En camino a la tienda',
      '1' => 'Tu pedido se está preparando en la tienda',
      '0' => 'Esperando confirmación de la tienda',
      _ => orderStatus(o['status']),
    };

    return AppPage(
      title: 'Seguimiento de entrega',
      nav: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bottomSheetHeight =
              constraints.maxHeight * sheetExtent.clamp(0.16, 0.92);

          return Stack(
            children: [
              Positioned.fill(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: tp.origin,
                    zoom: 15.5,
                  ),
                  onMapCreated: (controller) {
                    map = controller;
                    fitMap();
                  },
                  mapToolbarEnabled: false,
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  markers: _buildMarkers(tp, o, detail),
                  polylines: _buildPolylines(tp),
                ),
              ),

              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: AnimatedOpacity(
                  opacity: sheetExtent > 0.70 ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: sheetExtent > 0.70,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: brandSurface,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: brandPrimary.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  st == '4'
                                      ? Icons.directions_bike_rounded
                                      : st == '3'
                                      ? Icons.storefront_rounded
                                      : Icons.restaurant_rounded,
                                  color: brandPrimary,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      statusTitle,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${string(o['store'], 'Tienda')} · #${string(o['id'])}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: muted,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 20,
                                  color: muted,
                                ),
                                tooltip: 'Actualizar pedido',
                                onPressed: () => load(background: false),
                              ),
                            ],
                          ),
                          if (hasDriver) ...[
                            const Divider(height: 14),
                            Row(
                              children: [
                                Icon(
                                  vehicle.icon,
                                  size: 18,
                                  color: brandPrimary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${o['dboy']} (${vehicle.label})',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (driverPhone.isNotEmpty)
                                  IconButton.filledTonal(
                                    icon: const Icon(
                                      Icons.phone_rounded,
                                      size: 16,
                                    ),
                                    tooltip: 'Llamar al repartidor',
                                    style: IconButton.styleFrom(
                                      backgroundColor: brandSoft,
                                      foregroundColor: brandPrimary,
                                      minimumSize: const Size(34, 34),
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () => openLink(
                                      context,
                                      Uri(scheme: 'tel', path: driverPhone),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              Positioned(
                right: 16,
                bottom: bottomSheetHeight + 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ActionChip(
                      avatar: Icon(
                        sheetExtent < 0.25
                            ? Icons.receipt_long_rounded
                            : Icons.map_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                      label: Text(
                        sheetExtent < 0.25
                            ? 'Ver detalles'
                            : 'Ver todo el mapa',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      backgroundColor: brandSoft,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onPressed: toggleSheet,
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'recenter_route_user',
                      tooltip: 'Ver ruta completa',
                      backgroundColor: brandSurface,
                      foregroundColor: brandDark,
                      elevation: 4,
                      onPressed: () => fitMap(force: true),
                      child: const Icon(Icons.crop_free_rounded, size: 20),
                    ),
                    if (tp.driver != null) ...[
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'center_driver_user',
                        tooltip: 'Centrar repartidor',
                        backgroundColor: brandSurface,
                        foregroundColor: brandPrimary,
                        elevation: 4,
                        onPressed: () {
                          map?.animateCamera(
                            CameraUpdate.newLatLngZoom(tp.driver!, 16.5),
                          );
                        },
                        child: const Icon(
                          Icons.directions_bike_rounded,
                          size: 20,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              DraggableScrollableSheet(
                controller: sheetController,
                initialChildSize: 0.32,
                minChildSize: 0.16,
                maxChildSize: 0.92,
                snap: true,
                snapSizes: const [0.16, 0.32, 0.60, 0.92],
                builder: (context, scrollController) => Material(
                  color: brandSurface,
                  elevation: 12,
                  shadowColor: const Color(0x33000000),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: toggleSheet,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 8),
                          child: Center(
                            child: Container(
                              width: 44,
                              height: 5,
                              decoration: BoxDecoration(
                                color: brandBorder,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  string(o['store'], 'Tu pedido'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: ink,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'PEDIDO #${string(o['id'], widget.id)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: brandSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${string(o['currency'], app.currency)}${amount(o['total'])}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: brandPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: sheetExtent < 0.35
                                ? 'Ver detalles'
                                : 'Ver todo el mapa',
                            onPressed: toggleSheet,
                            icon: Icon(
                              sheetExtent < 0.35
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Section(
                        child: InfoRow(
                          orderStatus(o['status']),
                          const {
                                '0': 'Esperando confirmación de la tienda.',
                                '1': 'Tu pedido está siendo preparado.',
                                '2': 'Este pedido fue cancelado.',
                                '3': 'Repartidor asignado a tu pedido.',
                                '4': 'Tu pedido va en camino a tu domicilio.',
                                '5': 'Pedido entregado. ¡Que lo disfrutes!',
                              }[string(o['st'])] ??
                              '',
                          icon: Icons.check_circle_outline,
                        ),
                      ),
                      if (string(o['payment']) == '1' &&
                          present(o['delivery_otp']) &&
                          number(o['st']) >= 3 &&
                          number(o['st']) < 5)
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF302719),
                              border: Border.all(
                                color: const Color(0xFFFFB300),
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.vpn_key_rounded,
                                      size: 18,
                                      color: Color(0xFFFFC85F),
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'CÓDIGO OTP DE ENTREGA',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.5,
                                        color: Color(0xFFFFD77E),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  string(o['delivery_otp']),
                                  style: const TextStyle(
                                    fontSize: 34,
                                    color: brandPrimary,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Entrégalo al repartidor solo cuando recibas tu pedido y pagues en efectivo.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 11, color: muted),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (hasDriver)
                        Section(
                          child: InfoRow(
                            'Repartidor asignado',
                            '${o['dboy']}\n${o['dboy_phone']}'
                                '${present(o['dboy_vehicle']) ? '\n${vehicle.label}' : ''}',
                            icon: vehicle.icon,
                            onTap: driverPhone.isEmpty
                                ? null
                                : () => openLink(
                                    context,
                                    Uri(scheme: 'tel', path: driverPhone),
                                  ),
                          ),
                        ),
                      if (bank != null)
                        InfoRow(
                          'Completar verificación bancaria',
                          'Continuar con el banco',
                          icon: Icons.open_in_new,
                          onTap: () => openLink(context, bank),
                        ),
                      if (instructions)
                        Section(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Heading(
                                paynet
                                    ? 'Referencia Paynet'
                                    : 'Instrucciones SPEI',
                                subtitle: paynet
                                    ? 'Usa esta referencia para pagar tu pedido en tiendas autorizadas.'
                                    : 'Transfiere exactamente este monto a la cuenta CLABE mostrada abajo.',
                              ),
                              Text(
                                paymentStatus(o['payment_gateway_status']),
                                style: const TextStyle(
                                  color: brandPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              for (final field in [
                                ('REFERENCIA', o['payment_reference']),
                                ('CLABE INTERBANCARIA', meta['clabe']),
                                ('BANCO', meta['bank']),
                                ('FECHA LÍMITE', meta['due_date']),
                              ])
                                if (present(field.$2))
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          field.$1,
                                          style: const TextStyle(
                                            color: muted,
                                            fontSize: 10,
                                          ),
                                        ),
                                        SelectableText(
                                          string(field.$2),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              InfoRow(
                                'Descargar Ficha de Pago (PDF)',
                                'Necesaria para pagar en ${paynet ? 'tiendas' : 'tu banca'}',
                                icon: Icons.picture_as_pdf_outlined,
                                onTap: () => openLink(
                                  context,
                                  Uri.parse(app.config.siteUrl).resolve(
                                    'thank-you/${o['id']}/payment-instructions.pdf',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      const Heading('Resumen del pedido', size: 18),
                      Section(
                        child: Column(
                          children: [
                            InfoRow(
                              'Dirección de entrega',
                              string(detail['address'], 'Tu domicilio'),
                              icon: Icons.location_on_outlined,
                            ),
                            const Divider(height: 20),
                            InfoRow(
                              'Método de pago',
                              paymentLabels[string(o['payment'])] ?? '',
                              icon: Icons.credit_card,
                            ),
                            const Divider(height: 20),
                            TotalRow(
                              'Total del pedido',
                              '${string(o['currency'], app.currency)}${amount(o['total'])}',
                              total: true,
                            ),
                            if (truth(o['chat'])) ...[
                              const SizedBox(height: 12),
                              ActionButton(
                                'Chat con la tienda',
                                icon: Icons.chat_outlined,
                                onPressed: () => openLink(
                                  context,
                                  app.config.whatsapp(
                                    o['wno'],
                                    'Hola *${o['store']}*, mi pedido es el ${o['id']} y quisiera saber el estado de mi orden.',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCompletedReceiptView(
    BuildContext context,
    Json o,
    Json meta,
    Json detail,
  ) {
    final bank = string(o['payment']) == '2'
        ? bankVerificationUri(meta['redirect_url'], o['payment_gateway_status'])
        : null;
    final paynet = string(o['payment']) == '4';
    final instructions =
        o['payment_gateway'] == 'openpay' &&
        ['3', '4'].contains(string(o['payment']));

    return AppPage(
      title: 'Detalle del pedido',
      nav: false,
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: brandSoft,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PEDIDO #${string(o['id'], widget.id)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    string(o['store'], 'Tu pedido'),
                    style: const TextStyle(
                      fontSize: 24,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Total del pedido',
                    style: TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${string(o['currency'], app.currency)}${amount(o['total'])}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Section(
                    child: InfoRow(
                      orderStatus(o['status']),
                      const {
                            '0': 'Esperando confirmación de la tienda.',
                            '1': 'Tu pedido está siendo preparado.',
                            '2': 'Este pedido fue cancelado.',
                            '3': 'Repartidor asignado a tu pedido.',
                            '4': 'Tu pedido va en camino a tu domicilio.',
                            '5': 'Pedido entregado. ¡Que lo disfrutes!',
                          }[string(o['st'])] ??
                          '',
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                  if (bank != null)
                    InfoRow(
                      'Completar verificación bancaria',
                      'Continuar con el banco',
                      icon: Icons.open_in_new,
                      onTap: () => openLink(context, bank),
                    ),
                  if (instructions)
                    Section(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Heading(
                            paynet ? 'Referencia Paynet' : 'Instrucciones SPEI',
                            subtitle: paynet
                                ? 'Usa esta referencia para pagar tu pedido en tiendas autorizadas.'
                                : 'Transfiere exactamente este monto a la cuenta CLABE mostrada abajo.',
                          ),
                          Text(
                            paymentStatus(o['payment_gateway_status']),
                            style: const TextStyle(
                              color: brandPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          for (final field in [
                            ('REFERENCIA', o['payment_reference']),
                            ('CLABE INTERBANCARIA', meta['clabe']),
                            ('BANCO', meta['bank']),
                            ('FECHA LÍMITE', meta['due_date']),
                          ])
                            if (present(field.$2))
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      field.$1,
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 10,
                                      ),
                                    ),
                                    SelectableText(
                                      string(field.$2),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          InfoRow(
                            'Descargar Ficha de Pago (PDF)',
                            'Necesaria para pagar en ${paynet ? 'tiendas' : 'tu banca'}',
                            icon: Icons.picture_as_pdf_outlined,
                            onTap: () => openLink(
                              context,
                              Uri.parse(app.config.siteUrl).resolve(
                                'thank-you/${o['id']}/payment-instructions.pdf',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Heading('Resumen del pedido', size: 20),
                  Section(
                    child: Column(
                      children: [
                        InfoRow(
                          'Número de pedido',
                          '#${o['id']}',
                          icon: Icons.receipt_long_outlined,
                        ),
                        const Divider(height: 28),
                        if (present(o['dboy_phone']))
                          InfoRow(
                            'Repartidor',
                            '${o['dboy']}\n${o['dboy_phone']}'
                                '${present(o['dboy_vehicle']) ? '\n${DeliveryVehicle.from(o['dboy_vehicle']).label}' : ''}',
                            icon: DeliveryVehicle.from(o['dboy_vehicle']).icon,
                            onTap: () => openLink(
                              context,
                              Uri(
                                scheme: 'tel',
                                path: string(o['dboy_phone'])
                                    .replaceAll(RegExp(r'[^\d+]'), ''),
                              ),
                            ),
                          ),
                        InfoRow(
                          'Método de pago',
                          paymentLabels[string(o['payment'])] ?? '',
                          icon: Icons.credit_card,
                        ),
                        const Divider(height: 28),
                        TotalRow(
                          'Total del pedido',
                          '${string(o['currency'], app.currency)}${amount(o['total'])}',
                          total: true,
                        ),
                        const SizedBox(height: 12),
                        if (truth(o['chat']))
                          ActionButton(
                            'Chat con la tienda',
                            icon: Icons.chat_outlined,
                            onPressed: () => openLink(
                              context,
                              app.config.whatsapp(
                                o['wno'],
                                'Hola *${o['store']}*, mi pedido es el ${o['id']} y quisiera saber el estado de mi orden.',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
