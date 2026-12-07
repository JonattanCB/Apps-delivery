import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../app/app_scope.dart';
import '../../models/json.dart';
import 'ui.dart';

class CoverageMap extends StatelessWidget {
  const CoverageMap(this.locations, {super.key});
  final List<dynamic> locations;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lat =
        double.tryParse(app.session.get('current_lat')) ??
        double.tryParse(app.config.get('DEFAULT_LATITUDE')) ??
        -12.0651;
    final lng =
        double.tryParse(app.session.get('current_lng')) ??
        double.tryParse(app.config.get('DEFAULT_LONGITUDE')) ??
        -75.2049;
    final key = app.config.get('GOOGLE_MAPS_API_KEY');
    if (key.isEmpty || key.startsWith('TU_')) {
      return Section(
        child: Info(
          'Tu zona de reparto',
          'Ver el mapa de la zona',
          icon: Icons.map_outlined,
          onTap: () => openLink(
            context,
            Uri.parse(
              app.config.get(
                'GOOGLE_MAPS_URL',
                'https://www.google.com/maps/search/',
              ),
            ).replace(queryParameters: {'api': '1', 'query': '$lat,$lng'}),
          ),
        ),
      );
    }
    final markers = <Marker>{};
    for (var index = 0; index < locations.length; index++) {
      final point = locations[index];
      if (point is! List || point.length < 2) continue;
      final y = double.tryParse(string(point[0])),
          x = double.tryParse(string(point[1]));
      if (y == null ||
          x == null ||
          y.abs() > 90 ||
          x.abs() > 180 ||
          (y == 0 && x == 0)) {
        continue;
      }
      markers.add(
        Marker(
          markerId: MarkerId('zone-$index'),
          position: LatLng(y, x),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
        ),
      );
    }
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: isLandscape ? 170 : 230,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(lat, lng),
            zoom: 13,
          ),
          markers: markers,
          mapToolbarEnabled: false,
          zoomControlsEnabled: false,
        ),
      ),
    );
  }
}
