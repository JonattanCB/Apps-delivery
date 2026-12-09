import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../config/app_config.dart';
import '../models/json.dart';
import 'api_service.dart';

class MapsService {
  MapsService(this.config, this.api);
  final AppConfig config;
  final Api api;
  Future<Json> request(String url, Map<String, String> query) async {
    final response = await api.client
        .get(
          Uri.parse(url).replace(
            queryParameters: {
              ...query,
              'key': config.mapsKey,
              'language': 'es',
            },
          ),
        )
        .timeout(const Duration(seconds: 15));
    final data = object(jsonDecode(response.body));
    if (data['status'] != 'OK' && data['status'] != 'ZERO_RESULTS') {
      throw ApiException(
        string(data['error_message'], 'No se pudo consultar Google Maps.'),
      );
    }
    return data;
  }

  Future<List<Json>> search(String input) async {
    try {
      final res = await request(
        Uri.parse(config.get('GOOGLE_PLACES_URL'))
            .resolve('autocomplete/json')
            .toString(),
        {'input': input, 'components': 'country:pe'},
      );
      final predictions = rows(res['predictions']);
      if (predictions.isNotEmpty) return predictions;
    } catch (_) {
      // Fallback a Nominatim si Google Places falla o no tiene facturación.
    }
    return _searchNominatim(input);
  }

  Future<List<Json>> _searchNominatim(String input) async {
    try {
      final trimmed = input.trim().toLowerCase();
      if (trimmed == 'peru' || trimmed == 'perú') {
        return [
          {
            'place_id':
                'osm:-12.06513|-75.20486|${Uri.encodeComponent('Huancayo, Junín, Perú')}|',
            'description': 'Huancayo, Junín, Perú',
            'structured_formatting': {
              'main_text': 'Huancayo',
              'secondary_text': 'Junín, Perú',
            },
          },
          {
            'place_id':
                'osm:-9.07493|-78.59422|${Uri.encodeComponent('Chimbote, Áncash, Perú')}|',
            'description': 'Chimbote, Áncash, Perú',
            'structured_formatting': {
              'main_text': 'Chimbote',
              'secondary_text': 'Áncash, Perú',
            },
          },
          {
            'place_id':
                'osm:-8.11578|-79.02574|${Uri.encodeComponent('Trujillo, La Libertad, Perú')}|',
            'description': 'Trujillo, La Libertad, Perú',
            'structured_formatting': {
              'main_text': 'Trujillo',
              'secondary_text': 'La Libertad, Perú',
            },
          },
        ];
      }
      final url = Uri.parse('https://nominatim.openstreetmap.org/search')
          .replace(
            queryParameters: {
              'format': 'json',
              'q': input,
              'countrycodes': 'pe',
              'accept-language': 'es',
            },
          );
      final response = await api.client
          .get(
            url,
            headers: {'User-Agent': 'AltokeApp/1.0 (${config.siteUrl})'},
          )
          .timeout(const Duration(seconds: 8));
      final list = rows(jsonDecode(utf8.decode(response.bodyBytes)));
      return list.map((item) {
        final lat = number(item['lat']);
        final lng = number(item['lon']);
        final displayName = string(item['display_name']);
        final name = string(item['name'], displayName);
        return {
          'place_id': 'osm:$lat|$lng|${Uri.encodeComponent(displayName)}|',
          'description': displayName,
          'structured_formatting': {
            'main_text': name,
            'secondary_text': displayName.startsWith('$name, ')
                ? displayName.replaceFirst('$name, ', '')
                : displayName,
          },
        };
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Json> _reverseGeocodeNominatim(LatLng point) async {
    final url = Uri.parse('https://nominatim.openstreetmap.org/reverse')
        .replace(
          queryParameters: {
            'format': 'json',
            'lat': point.latitude.toString(),
            'lon': point.longitude.toString(),
            'accept-language': 'es',
          },
        );
    final response = await api.client
        .get(url, headers: {'User-Agent': 'AltokeApp/1.0 (${config.siteUrl})'})
        .timeout(const Duration(seconds: 8));
    final data = object(jsonDecode(utf8.decode(response.bodyBytes)));
    final address = string(data['display_name']);
    if (address.isEmpty) {
      throw const ApiException('No encontramos una dirección para este punto.');
    }
    final addressMap = object(data['address']);
    final postal = addressMap['postcode']?.toString();
    return {
      'lat': point.latitude,
      'lng': point.longitude,
      'address': address,
      'postal': postal,
    };
  }

  Json _fallbackCoordinateAddress(LatLng point) => {
    'lat': point.latitude,
    'lng': point.longitude,
    'address':
        'Ubicación seleccionada (${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)})',
    'postal': null,
  };

  Future<Json> geocode({LatLng? point, String? placeId}) async {
    if (placeId != null && placeId.startsWith('osm:')) {
      final parts = placeId.substring(4).split('|');
      if (parts.length >= 3) {
        return {
          'lat': double.tryParse(parts[0]) ?? 0.0,
          'lng': double.tryParse(parts[1]) ?? 0.0,
          'address': Uri.decodeComponent(parts[2]),
          'postal': parts.length > 3 && parts[3].isNotEmpty
              ? Uri.decodeComponent(parts[3])
              : null,
        };
      }
    }
    try {
      final data = await request(config.get('GOOGLE_GEOCODING_URL'), {
        'region': 'pe',
        if (point != null) 'latlng': '${point.latitude},${point.longitude}',
        'place_id': ?placeId,
      });
      final first = rows(data['results']).firstOrNull;
      if (first != null) {
        final location = object(object(first['geometry'])['location']);
        final postal = rows(first['address_components'])
            .where((c) => values(c['types']).contains('postal_code'))
            .firstOrNull;
        return {
          'lat': location['lat'],
          'lng': location['lng'],
          'address': first['formatted_address'],
          'postal': postal?['long_name'],
        };
      }
    } catch (_) {
      // Fallback si Google Maps Geocoding falla o carece de facturación.
    }

    if (point != null) {
      try {
        return await _reverseGeocodeNominatim(point);
      } catch (_) {
        return _fallbackCoordinateAddress(point);
      }
    }
    throw const ApiException('No encontramos una dirección para este punto.');
  }

  Future<LatLng> current({bool requestPermission = true}) async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      if (!requestPermission) {
        throw const LocationAccessException(LocationFailure.denied);
      }
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationAccessException(LocationFailure.deniedForever);
    }
    if (permission == LocationPermission.denied) {
      throw const LocationAccessException(LocationFailure.denied);
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationAccessException(LocationFailure.disabled);
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } on TimeoutException {
      throw const LocationAccessException(LocationFailure.unavailable);
    } on LocationServiceDisabledException {
      throw const LocationAccessException(LocationFailure.disabled);
    } on PermissionDeniedException {
      final updated = await Geolocator.checkPermission();
      throw LocationAccessException(
        updated == LocationPermission.deniedForever
            ? LocationFailure.deniedForever
            : LocationFailure.denied,
      );
    }
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<List<LatLng>> computeRoute(LatLng origin, LatLng destination) async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}?overview=full&geometries=polyline',
      );
      final response = await api.client
          .get(
            url,
            headers: {'User-Agent': 'AltokeApp/1.0 (${config.siteUrl})'},
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = object(jsonDecode(utf8.decode(response.bodyBytes)));
        if (data['code'] == 'Ok') {
          final routeList = rows(data['routes']);
          if (routeList.isNotEmpty) {
            final first = object(routeList.first);
            final polyline = string(first['geometry']);
            final points = decodePolyline(polyline);
            if (points.length >= 2) return points;
          }
        }
      }
    } catch (_) {
      // Fallback a línea recta si no hay conexión o falla OSRM
    }
    return [origin, destination];
  }

  static List<LatLng> decodePolyline(String encoded) {
    final points = <LatLng>[];
    var index = 0, lat = 0, lng = 0;
    int component() {
      var value = 0, shift = 0;
      while (true) {
        if (index >= encoded.length || shift > 30) {
          return 0;
        }
        final byte = encoded.codeUnitAt(index++) - 63;
        if (byte < 0 || byte > 63) {
          return 0;
        }
        value |= (byte & 31) << shift;
        shift += 5;
        if (byte < 32) return (value & 1) == 1 ? ~(value >> 1) : value >> 1;
      }
    }

    while (index < encoded.length) {
      lat += component();
      lng += component();
      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }
}

enum LocationFailure { denied, deniedForever, disabled, unavailable }

class LocationAccessException implements Exception {
  const LocationAccessException(this.reason);
  final LocationFailure reason;
  String get message => switch (reason) {
    LocationFailure.denied => 'No diste permiso para usar tu ubicación. Puedes volver a intentarlo o buscar tu dirección manualmente.',
    LocationFailure.deniedForever => 'El permiso de ubicación está desactivado para Altoke. Actívalo en Ajustes o busca tu dirección manualmente.',
    LocationFailure.disabled => 'La ubicación del dispositivo está apagada. Actívala para centrar el mapa en tu posición actual.',
    LocationFailure.unavailable => 'No pudimos obtener tu ubicación actual. Intenta de nuevo o busca tu dirección manualmente.',
  };
  @override
  String toString() => message;
}
