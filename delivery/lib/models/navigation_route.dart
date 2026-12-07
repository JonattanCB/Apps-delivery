import 'json.dart';

class NavigationPoint {
  const NavigationPoint(this.latitude, this.longitude);
  final double latitude, longitude;
  static NavigationPoint? parse(dynamic lat, dynamic lng) {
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
    return NavigationPoint(y, x);
  }

  Json get json => {'latitude': latitude, 'longitude': longitude};
  @override
  bool operator ==(Object other) =>
      other is NavigationPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;
  @override
  int get hashCode => Object.hash(latitude, longitude);
}

class NavigationStep {
  const NavigationStep(this.instruction, this.end);
  final String instruction;
  final NavigationPoint? end;
}

class NavigationRoute {
  const NavigationRoute({
    required this.points,
    required this.steps,
    required this.distanceMeters,
    required this.durationSeconds,
    this.warnings = const [],
  });
  final List<NavigationPoint> points;
  final List<NavigationStep> steps;
  final double distanceMeters, durationSeconds;
  final List<String> warnings;
  String get distanceLabel => distanceMeters >= 1000
      ? '${(distanceMeters / 1000).toStringAsFixed(1)} km'
      : '${distanceMeters.round()} m';
  String get durationLabel => durationSeconds >= 3600
      ? '${(durationSeconds / 3600).floor()} h ${((durationSeconds % 3600) / 60).ceil()} min'
      : '${(durationSeconds / 60).ceil().clamp(1, 999)} min';
  factory NavigationRoute.fromGoogle(Json raw) {
    final steps = <NavigationStep>[];
    for (final leg in rows(raw['legs'])) {
      for (final step in rows(leg['steps'])) {
        final end = object(object(step['endLocation'])['latLng']);
        final text = string(
          object(step['navigationInstruction'])['instructions'],
        );
        if (text.isNotEmpty) {
          steps.add(
            NavigationStep(
              text,
              NavigationPoint.parse(end['latitude'], end['longitude']),
            ),
          );
        }
      }
    }
    return NavigationRoute(
      points: decodePolyline(
        string(object(raw['polyline'])['encodedPolyline']),
      ),
      steps: steps,
      distanceMeters: number(raw['distanceMeters']),
      durationSeconds:
          double.tryParse(string(raw['duration']).replaceAll('s', '')) ?? 0,
      warnings: (raw['warnings'] is List ? raw['warnings'] as List : const [])
          .map((v) => string(v))
          .where((v) => v.isNotEmpty)
          .toList(),
    );
  }
  factory NavigationRoute.fromOsrm(Json raw) {
    final steps = <NavigationStep>[];
    final routeList = rows(raw['routes']);
    if (routeList.isEmpty) {
      throw const FormatException('Ruta no encontrada en OSRM');
    }
    final first = object(routeList.first);
    for (final leg in rows(first['legs'])) {
      for (final step in rows(leg['steps'])) {
        final maneuver = object(step['maneuver']);
        final loc = maneuver['location'] is List
            ? maneuver['location'] as List
            : const [];
        final end = loc.length >= 2
            ? NavigationPoint.parse(loc[1], loc[0])
            : null;
        final name = string(step['name']);
        final type = string(maneuver['type']);
        final modifier = string(maneuver['modifier']);
        String instruction;
        if (type == 'depart') {
          instruction = name.isNotEmpty
              ? 'Inicia por $name'
              : 'Inicia el recorrido';
        } else if (type == 'arrive') {
          instruction = 'Llegada al destino';
        } else if (type == 'roundabout' || type == 'rotary') {
          instruction = name.isNotEmpty
              ? 'En la rotonda toma la salida hacia $name'
              : 'En la rotonda continúa hacia el destino';
        } else if (type == 'turn') {
          final dir = modifier == 'left'
              ? 'a la izquierda'
              : modifier == 'right'
              ? 'a la derecha'
              : modifier.contains('left')
              ? 'a la izquierda'
              : modifier.contains('right')
              ? 'a la derecha'
              : modifier == 'uturn'
              ? 'en U'
              : 'hacia';
          instruction = name.isNotEmpty ? 'Gira $dir en $name' : 'Gira $dir';
        } else {
          instruction = name.isNotEmpty
              ? 'Continúa por $name'
              : 'Continúa hacia el destino';
        }
        steps.add(NavigationStep(instruction, end));
      }
    }
    final points = decodePolyline(string(first['geometry']));
    if (points.length < 2) {
      throw const FormatException('Ruta sin geometría');
    }
    return NavigationRoute(
      points: points,
      steps: steps,
      distanceMeters: number(first['distance']),
      durationSeconds: number(first['duration']),
      warnings: const [],
    );
  }
  static List<NavigationPoint> decodePolyline(String encoded) {
    final points = <NavigationPoint>[];
    var index = 0, lat = 0, lng = 0;
    int component() {
      var value = 0, shift = 0;
      while (true) {
        if (index >= encoded.length || shift > 30) {
          throw const FormatException('Polyline incompleta');
        }
        final byte = encoded.codeUnitAt(index++) - 63;
        if (byte < 0 || byte > 63) {
          throw const FormatException('Polyline inválida');
        }
        value |= (byte & 31) << shift;
        shift += 5;
        if (byte < 32) return (value & 1) == 1 ? ~(value >> 1) : value >> 1;
      }
    }

    while (index < encoded.length) {
      lat += component();
      lng += component();
      final point = NavigationPoint.parse(lat / 1e5, lng / 1e5);
      if (point == null) {
        throw const FormatException('Coordenadas de ruta inválidas');
      }
      points.add(point);
    }
    return points;
  }
}
