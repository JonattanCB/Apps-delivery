import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/json.dart';
import '../models/navigation_route.dart';
import 'api_service.dart';

class RoutesService {
  RoutesService(this.config, {http.Client? client})
    : client = client ?? http.Client();
  final AppConfig config;
  final http.Client client;
  String get key {
    final routing = config.get('GOOGLE_ROUTES_API_KEY');
    return routing.isNotEmpty && !routing.startsWith('TU_')
        ? routing
        : config.get('GOOGLE_MAPS_API_KEY');
  }

  Future<NavigationRoute> compute(
    NavigationPoint origin,
    NavigationPoint destination, {
    required bool bicycle,
  }) async {
    String? serviceDisabledMsg;
    if (key.isNotEmpty && !key.startsWith('TU_')) {
      try {
        final response = await client
            .post(
              Uri.parse(
                config.get(
                  'GOOGLE_ROUTES_URL',
                  'https://routes.googleapis.com/directions/v2:computeRoutes',
                ),
              ),
              headers: {
                'Content-Type': 'application/json',
                'X-Goog-Api-Key': key,
                'X-Goog-FieldMask': 'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline,routes.legs.steps.navigationInstruction,routes.legs.steps.endLocation,routes.warnings',
              },
              body: jsonEncode({
                'origin': {
                  'location': {'latLng': origin.json},
                },
                'destination': {
                  'location': {'latLng': destination.json},
                },
                'travelMode': bicycle ? 'BICYCLE' : 'DRIVE',
                'languageCode': 'es',
                'regionCode': 'PE',
                'units': 'METRIC',
                'polylineQuality': 'HIGH_QUALITY',
              }),
            )
            .timeout(
              Duration(seconds: config.integer('ROUTES_TIMEOUT_SECONDS', 12)),
            );
        if (response.statusCode == 200) {
          final data = object(jsonDecode(utf8.decode(response.bodyBytes)));
          final candidates = rows(data['routes']);
          if (candidates.isNotEmpty) {
            final route = NavigationRoute.fromGoogle(candidates.first);
            if (route.points.length >= 2) {
              return route;
            }
          }
        } else {
          try {
            final failure = object(jsonDecode(utf8.decode(response.bodyBytes)));
            final details = rows(object(failure['error'])['details']);
            if (details.any((value) => value['reason'] == 'SERVICE_DISABLED')) {
              serviceDisabledMsg = 'El servicio de rutas no está habilitado. El mapa sigue disponible.';
            }
          } catch (_) {}
        }
      } catch (_) {
        // Fall back to OSRM below
      }
    }

    try {
      return await _computeOsrm(origin, destination, bicycle: bicycle);
    } on TimeoutException {
      if (serviceDisabledMsg != null) {
        throw ApiException(serviceDisabledMsg);
      }
      throw const ApiException(
        'El cálculo de la ruta tardó demasiado. Vuelve a intentarlo.',
      );
    } on http.ClientException {
      if (serviceDisabledMsg != null) {
        throw ApiException(serviceDisabledMsg);
      }
      throw const ApiException(
        'No se pudo cargar la ruta. Revisa tu conexión.',
      );
    } on FormatException {
      if (serviceDisabledMsg != null) {
        throw ApiException(serviceDisabledMsg);
      }
      throw const ApiException(
        'No se pudo leer el recorrido. Vuelve a intentarlo.',
      );
    } catch (_) {
      if (serviceDisabledMsg != null) {
        throw ApiException(serviceDisabledMsg);
      }
      throw const ApiException(
        'No se pudo calcular el recorrido. Intenta nuevamente más tarde.',
      );
    }
  }

  Future<NavigationRoute> _computeOsrm(
    NavigationPoint origin,
    NavigationPoint destination, {
    required bool bicycle,
  }) async {
    final mode = bicycle ? 'bike' : 'driving';
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/$mode/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}?overview=full&geometries=polyline&steps=true',
    );
    final response = await client
        .get(url, headers: {'User-Agent': 'DtodoDelivery/1.0 (dtodo.pe)'})
        .timeout(
          Duration(seconds: config.integer('ROUTES_TIMEOUT_SECONDS', 12)),
        );
    if (response.statusCode == 200) {
      final data = object(jsonDecode(utf8.decode(response.bodyBytes)));
      if (data['code'] == 'Ok') {
        return NavigationRoute.fromOsrm(data);
      }
    }
    if (bicycle) {
      final driveUrl = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}?overview=full&geometries=polyline&steps=true',
      );
      final driveResp = await client
          .get(
            driveUrl,
            headers: {'User-Agent': 'DtodoDelivery/1.0 (dtodo.pe)'},
          )
          .timeout(
            Duration(seconds: config.integer('ROUTES_TIMEOUT_SECONDS', 12)),
          );
      if (driveResp.statusCode == 200) {
        final data = object(jsonDecode(utf8.decode(driveResp.bodyBytes)));
        if (data['code'] == 'Ok') {
          return NavigationRoute.fromOsrm(data);
        }
      }
    }
    throw const ApiException(
      'No se pudo calcular el recorrido. Intenta nuevamente más tarde.',
    );
  }

  void dispose() => client.close();
}
