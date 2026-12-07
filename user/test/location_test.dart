import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:user_app_flutter/app/jalate_app.dart';
import 'package:user_app_flutter/controllers/app_controller.dart';
import 'package:user_app_flutter/config/app_config.dart';
import 'package:user_app_flutter/services/api_service.dart';
import 'package:user_app_flutter/services/maps_service.dart';

import 'fixtures.dart';

class FakeLocation extends GeolocatorPlatform {
  LocationPermission permission = LocationPermission.denied;
  LocationPermission answer = LocationPermission.whileInUse;
  bool enabled = true;
  int requests = 0, positions = 0, appSettings = 0, locationSettings = 0;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return permission = answer;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    positions++;
    return Position(
      latitude: -12.07,
      longitude: -75.21,
      timestamp: DateTime(2026, 11, 5),
      accuracy: 50,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  Future<bool> openAppSettings() async {
    appSettings++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettings++;
    return true;
  }
}

class FakeMap extends GoogleMapsFlutterPlatform {
  final created = <int>{};
  final cameras = <dynamic>[];
  MapObjects latestObjects = const MapObjects();
  @override
  Future<void> init(int mapId) async {}
  @override
  void dispose({required int mapId}) {}
  @override
  Future<void> animateCamera(CameraUpdate update, {required int mapId}) async {
    cameras.add(update.toJson());
  }

  @override
  Future<void> moveCamera(CameraUpdate update, {required int mapId}) async {
    cameras.add(update.toJson());
  }

  @override
  Future<void> updateMapConfiguration(
    MapConfiguration update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateMarkers(
    MarkerUpdates update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updatePolygons(
    PolygonUpdates update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updatePolylines(
    PolylineUpdates update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateCircles(
    CircleUpdates update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateHeatmaps(
    HeatmapUpdates update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateClusterManagers(
    ClusterManagerUpdates update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateGroundOverlays(
    GroundOverlayUpdates update, {
    required int mapId,
  }) async {}
  @override
  Future<void> updateTileOverlays({
    required Set<TileOverlay> newTileOverlays,
    required int mapId,
  }) async {}
  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapConfiguration mapConfiguration = const MapConfiguration(),
    MapObjects mapObjects = const MapObjects(),
  }) {
    latestObjects = mapObjects;
    if (created.add(creationId)) {
      cameras.add([
        'initial',
        widgetConfiguration.initialCameraPosition.target.toJson(),
      ]);
      onPlatformViewCreated(creationId);
    }
    return const ColoredBox(color: Color(0xFFEFF7D5));
  }

  @override
  Stream<CameraMoveStartedEvent> onCameraMoveStarted({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<CameraMoveEvent> onCameraMove({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<CameraIdleEvent> onCameraIdle({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<MarkerTapEvent> onMarkerTap({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<InfoWindowTapEvent> onInfoWindowTap({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<MarkerDragStartEvent> onMarkerDragStart({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<MarkerDragEvent> onMarkerDrag({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<MarkerDragEndEvent> onMarkerDragEnd({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<PolylineTapEvent> onPolylineTap({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<PolygonTapEvent> onPolygonTap({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<CircleTapEvent> onCircleTap({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<PointOfInterestTapEvent> onPointOfInterestTap({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<MapTapEvent> onTap({required int mapId}) => const Stream.empty();
  @override
  Stream<MapLongPressEvent> onLongPress({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<ClusterTapEvent> onClusterTap({required int mapId}) =>
      const Stream.empty();
  @override
  Stream<GroundOverlayTapEvent> onGroundOverlayTap({required int mapId}) =>
      const Stream.empty();
}

void main() {
  late GeolocatorPlatform originalLocation;
  late GoogleMapsFlutterPlatform originalMap;
  late FakeLocation device;
  late FakeMap map;
  setUp(() {
    originalLocation = GeolocatorPlatform.instance;
    originalMap = GoogleMapsFlutterPlatform.instance;
    device = FakeLocation();
    map = FakeMap();
    GeolocatorPlatform.instance = device;
    GoogleMapsFlutterPlatform.instance = map;
  });
  tearDown(() {
    GeolocatorPlatform.instance = originalLocation;
    GoogleMapsFlutterPlatform.instance = originalMap;
  });
  setUpAll(() async {
    final loader = FontLoader('Plus Jakarta Sans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'));
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  Future<AppController> app() async {
    final fixture = await FixtureServer().app();
    final config = AppConfig({
      'API_URL': 'https://example.test/api/',
      'GOOGLE_GEOCODING_URL': 'https://example.test/geocode',
      'GOOGLE_PLACES_URL': 'https://example.test/places/',
      'GOOGLE_MAPS_API_KEY': 'test',
    });
    return AppController(
      config,
      fixture.storage,
      Api(
        config,
        fixture.storage,
        client: MockClient((request) async {
          if (request.url.path == '/api/city') {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 2,
                    'name': 'Chimbote',
                    'lat': -9.0749,
                    'lng': -78.5942,
                    'max_km': 20,
                  },
                  {
                    'id': 3,
                    'name': 'Trujillo',
                    'lat': -8.1158,
                    'lng': -79.0257,
                    'max_km': 20,
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path.startsWith('/places/')) {
            expect(request.url.queryParameters['components'], 'country:pe');
            return http.Response('{"status":"OK","predictions":[]}', 200);
          }
          if (request.url.path == '/geocode') {
            expect(request.url.queryParameters['region'], 'pe');
            return http.Response(
              jsonEncode({
                'status': 'OK',
                'results': [
                  {
                    'formatted_address': 'Mi ubicación actual',
                    'geometry': {
                      'location': {'lat': -12.07, 'lng': -75.21},
                    },
                    'address_components': [],
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{"data":[]}', 200);
        }),
      ),
    );
  }

  test('Pide el permiso del sistema antes de obtener una posición', () async {
    final state = await app();
    final position = await state.location.current();
    expect(device.requests, 1);
    expect(device.positions, 1);
    expect(position, const LatLng(-12.07, -75.21));
  });
  test('La búsqueda de direcciones se limita a Perú', () async {
    await (await app()).location.search('Huancayo');
  });
  test(
    'La denegación permite continuar manualmente sin leer la ubicación',
    () async {
      device.answer = LocationPermission.denied;
      final state = await app();
      await expectLater(
        state.location.current(),
        throwsA(
          isA<LocationAccessException>().having(
            (e) => e.reason,
            'motivo',
            LocationFailure.denied,
          ),
        ),
      );
      expect(device.positions, 0);
    },
  );
  test(
    'No insiste con el diálogo del sistema si el permiso está bloqueado',
    () async {
      device.permission = LocationPermission.deniedForever;
      final state = await app();
      await expectLater(
        state.location.current(),
        throwsA(
          isA<LocationAccessException>().having(
            (e) => e.reason,
            'motivo',
            LocationFailure.deniedForever,
          ),
        ),
      );
      expect(device.requests, 0);
      expect(device.positions, 0);
    },
  );
  test('Distingue el GPS apagado del permiso denegado', () async {
    device.enabled = false;
    final state = await app();
    await expectLater(
      state.location.current(),
      throwsA(
        isA<LocationAccessException>().having(
          (e) => e.reason,
          'motivo',
          LocationFailure.disabled,
        ),
      ),
    );
    expect(device.requests, 1);
    expect(device.positions, 0);
  });
  test(
    'Inicio no vuelve a pedir permisos fuera de la pantalla de ubicación',
    () async {
      final state = await app();
      await expectLater(
        state.location.current(requestPermission: false),
        throwsA(isA<LocationAccessException>()),
      );
      expect(device.requests, 0);
      expect(device.positions, 0);
    },
  );
  testWidgets(
    'El primer arranque muestra anuncios y Perú sin pedir ubicación automáticamente',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = await app();
      await state.clearLocation();
      await tester.pumpWidget(
        RepaintBoundary(
          key: const Key('location-preview'),
          child: JalateApp(state: state),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Empezar a pedir'), findsOneWidget);
      expect(device.requests, 0);
      await tester.tap(find.text('Empezar a pedir'));
      await tester.pumpAndSettle();
      expect(find.text('Tu ubicación en Perú'), findsOneWidget);
      expect(map.cameras.toString(), contains('-9.19'));
      expect(map.cameras.toString(), contains('-75.0152'));
      expect(device.requests, 0);
      expect(device.positions, 0);
      expect(state.storage.hasLocation, isFalse);
      expect(map.latestObjects.markers, isEmpty);
      expect(map.latestObjects.circles, isEmpty);
      expect(
        tester.getSize(find.byKey(const Key('location-map-viewport'))).height,
        greaterThan(740 * .4),
      );
      expect(find.text('Confirmar ubicación').hitTestable(), findsOneWidget);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('location-preview')),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/previews/location_layout.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(png!.buffer.asUint8List());
        image.dispose();
      });
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'Muestra Perú antes del permiso y guarda la ubicación solo al confirmar',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = await app();
      await tester.pumpWidget(JalateApp(state: state, initialRoute: '/city'));
      await tester.pumpAndSettle();
      expect(device.requests, 0);
      expect(device.positions, 0);
      // A saved Peruvian address may be shown; a fresh install frames Peru.
      await tester.tap(find.text('Usar mi ubicación actual'));
      await tester.pumpAndSettle();
      expect(device.requests, 1);
      expect(device.positions, 1);
      expect(map.cameras.toString(), contains('-12.07'));
      expect(map.cameras.toString(), contains('-75.21'));
      expect(find.text('Mi ubicación actual'), findsOneWidget);
      expect(
        state.storage.get('current_lat'),
        '-12.0651',
        reason: 'No reemplaza la dirección confirmada hasta pulsar Confirmar ubicación.',
      );
      expect(
        tester
            .getBottomLeft(find.byKey(const Key('location-confirm-button')))
            .dy,
        lessThanOrEqualTo(844),
      );
      await tester.tap(find.text('Confirmar ubicación'));
      await tester.pumpAndSettle();
      expect(state.storage.get('current_lat'), '-12.07');
      expect(state.storage.get('current_lng'), '-75.21');
      expect(state.storage.get('jalate_user_onboarding_done'), '1');
      expect(find.text('ENTREGA EN'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'Permiso bloqueado ofrece ajustes y mantiene la búsqueda manual',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      device.permission = LocationPermission.deniedForever;
      await tester.pumpWidget(
        JalateApp(state: await app(), initialRoute: '/city'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar mi ubicación actual'));
      await tester.pumpAndSettle();
      expect(find.text('Abrir ajustes'), findsOneWidget);
      expect(find.text('Buscar dirección en Perú'), findsOneWidget);
      await tester.tap(find.text('Abrir ajustes'));
      await tester.pumpAndSettle();
      expect(device.appSettings, 1);
      expect(device.requests, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'El botón permanece abajo con teclado y letra ampliada en un móvil pequeño',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final state = await app();
      await state.clearLocation();
      await tester.pumpWidget(JalateApp(state: state, initialRoute: '/city'));
      await tester.pumpAndSettle();
      expect(find.text('Confirmar ubicación').hitTestable(), findsOneWidget);
      expect(
        tester
            .getBottomLeft(find.byKey(const Key('location-confirm-button')))
            .dy,
        lessThanOrEqualTo(400),
      );
      expect(device.requests, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'La cabecera permite cambiar el lugar de entrega sin pedir permiso automáticamente',
    (tester) async {
      await tester.pumpWidget(
        JalateApp(state: await FixtureServer().app(), initialRoute: '/home'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byTooltip('Mi cuenta'), findsNothing);
      await tester.tap(find.byKey(const Key('home-delivery-selector')));
      await tester.pumpAndSettle();
      expect(find.text('Tu ubicación en Perú'), findsOneWidget);
      expect(device.requests, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
