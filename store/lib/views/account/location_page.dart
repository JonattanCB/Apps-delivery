import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../app/app_scope.dart';
import '../../services/location_service.dart';
import '../widgets/ui.dart';

class LocationPage extends StatefulWidget {
  const LocationPage({super.key, this.initial});
  final LatLng? initial;
  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  late LatLng? point = widget.initial;
  final lat = TextEditingController(), lng = TextEditingController();
  bool busy = false;
  GoogleMapController? map;
  @override
  void initState() {
    super.initState();
    if (point != null) {
      lat.text = point!.latitude.toString();
      lng.text = point!.longitude.toString();
    }
  }

  @override
  void dispose() {
    lat.dispose();
    lng.dispose();
    map?.dispose();
    super.dispose();
  }

  void select(LatLng value) {
    setState(() {
      point = value;
      lat.text = value.latitude.toStringAsFixed(7);
      lng.text = value.longitude.toStringAsFixed(7);
    });
  }

  Future<void> gps() async {
    setState(() => busy = true);
    try {
      final p = await LocationService().current(requestPermission: true);
      if (!mounted) return;
      select(LatLng(p.latitude, p.longitude));
      await map?.animateCamera(CameraUpdate.newLatLngZoom(point!, 17));
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = AppScope.of(context).config.get('GOOGLE_MAPS_API_KEY');
    final maps = key.isNotEmpty && !key.startsWith('TU_');
    return Screen(
      title: 'Ubicación de la tienda',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Heading(
            'Marca el punto de recojo',
            subtitle: 'Usa tu ubicación o escribe las coordenadas. Confirma que el punto corresponda a tu tienda.',
          ),
          OutlinedButton.icon(
            onPressed: busy ? null : gps,
            icon: const Icon(Icons.my_location),
            label: Text(busy ? 'Buscando ubicación…' : 'Usar mi ubicación'),
          ),
          const SizedBox(height: 16),
          if (maps && point != null)
            SizedBox(
              height: 320,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: point!,
                    zoom: 17,
                  ),
                  onMapCreated: (c) => map = c,
                  onTap: select,
                  markers: {
                    Marker(
                      markerId: const MarkerId('store'),
                      position: point!,
                      draggable: true,
                      onDragEnd: select,
                    ),
                  },
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                  mapToolbarEnabled: false,
                ),
              ),
            ),
          if (!maps)
            const Section(
              child: Text('Puedes guardar la ubicación con GPS o coordenadas.'),
            ),
          const SizedBox(height: 16),
          Entry(
            lat,
            'Latitud',
            type: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
          ),
          Entry(
            lng,
            'Longitud',
            type: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () {
                    final a = double.tryParse(lat.text),
                        b = double.tryParse(lng.text);
                    if (a == null ||
                        b == null ||
                        !a.isFinite ||
                        !b.isFinite ||
                        a.abs() > 90 ||
                        b.abs() > 180) {
                      notice(context, 'Ingresa coordenadas válidas.');
                      return;
                    }
                    Navigator.pop(context, LatLng(a, b));
                  },
            child: const Text('Confirmar ubicación'),
          ),
        ],
      ),
    );
  }
}
