import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../controllers/location_controller.dart';
import '../../models/json.dart';
import '../../services/maps_service.dart';
import '../widgets/app_widgets.dart';

class LocationPage extends StatefulWidget {
  const LocationPage({super.key, this.saveToAccount = false});
  final bool saveToAccount;
  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage>
    with WidgetsBindingObserver, PageActions {
  final search = TextEditingController(),
      address = TextEditingController(),
      landmark = TextEditingController();
  final searchFocus = FocusNode(debugLabel: 'location-search');
  GoogleMapController? controller;
  late LocationController maps;
  List<Json> predictions = [];
  static const peruCenter = LatLng(-9.19, -75.0152);
  LatLng center = peruCenter;
  bool ready = false, candidate = false, resolving = false;
  String? postal;
  bool locating = false, locationGranted = false, awaitingSettings = false;
  LocationAccessException? locationIssue;
  Timer? debounce;
  int searchVersion = 0, geocodeVersion = 0;
  @override
  void initState() {
    super.initState();
    maps = app.location;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() => perform(() async {
    if (app.storage.hasLocation &&
        inPeruViewport(
          number(app.storage.get('current_lat')),
          number(app.storage.get('current_lng')),
        )) {
      center = LatLng(
        number(app.storage.get('current_lat')),
        number(app.storage.get('current_lng')),
      );
      address.text = app.storage.get('current_add');
      candidate = address.text.isNotEmpty;
    }
    ready = true;
    unawaited(loadCities());
    // Show Peru first. Request location only after an explicit tap.
  });

  Future<void> loadCities() async {
    try {
      await app.location.city();
    } catch (_) {
      /* Cached coverage stays available when the server is offline. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && awaitingSettings && mounted) {
      awaitingSettings = false;
      unawaited(useCurrent());
    }
  }

  Future<void> fixLocationIssue() async {
    final issue = locationIssue;
    if (issue == null) return;
    if (issue.reason == LocationFailure.deniedForever ||
        issue.reason == LocationFailure.disabled) {
      awaitingSettings = true;
      try {
        final opened = issue.reason == LocationFailure.disabled
            ? await maps.openLocationSettings()
            : await maps.openAppSettings();
        if (!opened && mounted) {
          awaitingSettings = false;
          toast(
            context,
            'Abre los ajustes del dispositivo para activar la ubicación de D’todo!.',
          );
        }
      } catch (_) {
        awaitingSettings = false;
        if (mounted) {
          toast(
            context,
            'Abre los ajustes del dispositivo o navegador para permitir el acceso a tu ubicación.',
          );
        }
      }
    } else {
      await useCurrent();
    }
  }

  Future<void> locateCurrent() async {
    if (mounted) {
      setState(() {
        locating = true;
        locationIssue = null;
      });
    }
    try {
      final point = await maps.current();
      if (!mounted) return;
      setState(() {
        center = point;
        candidate = true;
        locationGranted = true;
        address.clear();
      });
      await controller?.animateCamera(CameraUpdate.newLatLngZoom(point, 16));
      await resolve();
    } on LocationAccessException catch (issue) {
      if (mounted) {
        setState(() {
          locationIssue = issue;
          locationGranted = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => locationIssue = const LocationAccessException(
            LocationFailure.unavailable,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    searchVersion++;
    geocodeVersion++;
    debounce?.cancel();
    controller?.dispose();
    searchFocus.dispose();
    search.dispose();
    address.dispose();
    landmark.dispose();
    super.dispose();
  }

  void query(String value) {
    debounce?.cancel();
    final version = ++searchVersion;
    if (value.trim().isEmpty) {
      setState(() => predictions = []);
      return;
    }
    debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final data = await maps.search(value);
        if (mounted && version == searchVersion) {
          setState(() => predictions = data);
        }
      } catch (e) {
        if (mounted && version == searchVersion) toast(context, e);
      }
    });
  }

  Future<void> select(Json item) => perform(() async {
    final version = ++geocodeVersion;
    final location = await maps.geocode(placeId: string(item['place_id']));
    if (!mounted || version != geocodeVersion) return;
    searchVersion++;
    search.clear();
    predictions = [];
    final lat = number(location['lat']), lng = number(location['lng']);
    final isPeruCentroid =
        (lat == -6.8699697 && lng == -75.0458515) ||
        string(location['address']).trim().toLowerCase() == 'perú';
    if (isPeruCentroid) {
      center = const LatLng(-12.06513, -75.20486);
      candidate = true;
      resolving = false;
      await controller?.animateCamera(CameraUpdate.newLatLngZoom(center, 15));
      await resolve();
      return;
    }
    center = LatLng(lat, lng);
    address.text = string(location['address']);
    postal = location['postal']?.toString();
    candidate = true;
    resolving = false;
    await controller?.animateCamera(CameraUpdate.newLatLngZoom(center, 16));
  });
  Future<void> resolve() async {
    if (!candidate) return;
    final version = ++geocodeVersion;
    if (mounted) setState(() => resolving = true);
    try {
      final location = await maps.geocode(point: center);
      if (mounted && version == geocodeVersion) {
        setState(() {
          address.text = string(location['address']);
          postal = location['postal']?.toString();
        });
      }
    } catch (e) {
      if (mounted && version == geocodeVersion) {
        setState(() {
          address.text =
              'Ubicación (${center.latitude.toStringAsFixed(4)}, ${center.longitude.toStringAsFixed(4)})';
        });
      }
    } finally {
      if (mounted && version == geocodeVersion) {
        setState(() => resolving = false);
      }
    }
  }

  Future<void> useCurrent() => perform(locateCurrent);
  Future<void> save() => perform(() async {
    if (!candidate || address.text.trim().isEmpty || resolving) return;
    if (widget.saveToAccount) {
      final response = await app.location.saveAddress({
        'user_id': app.storage.get('user_id'),
        'lat': center.latitude,
        'lng': center.longitude,
        'address': address.text,
        'landmark': landmark.text,
      });
      if (response['error'] == true || response['msg'] == 'error') {
        throw Exception(
          string(
            response['message'] ?? response['error'],
            'No se pudo guardar la dirección.',
          ),
        );
      }
      await app.storage.set('checkout_pending_address_refresh', '1');
    } else {
      await app.storage.set('jalate_user_onboarding_done', '1');
      await app.storage.set('jalate_skip_auto_location_once', '1');
    }
    await app.saveLocation(
      center.latitude,
      center.longitude,
      address.text,
      postal: postal ?? '',
      nearest: !widget.saveToAccount,
    );
    if (!mounted) return;
    if (widget.saveToAccount) {
      Navigator.pop(context, true);
    } else {
      go(context, '/home', root: true);
    }
  });
  Future<void> _jumpToCity(String name, LatLng point) async {
    geocodeVersion++;
    setState(() {
      center = point;
      candidate = true;
      address.clear();
      postal = null;
    });
    await controller?.animateCamera(CameraUpdate.newLatLngZoom(point, 15));
    await resolve();
  }

  void _showCityPicker() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final cities = [
          {
            'name': 'Huancayo',
            'desc': 'Junín, Perú · Cobertura principal',
            'lat': -12.06513,
            'lng': -75.20486,
          },
          {
            'name': 'Chimbote',
            'desc': 'Áncash, Perú · Cobertura disponible',
            'lat': -9.0749326,
            'lng': -78.5942244,
          },
          {
            'name': 'Trujillo',
            'desc': 'La Libertad, Perú · Cobertura disponible',
            'lat': -8.1157846,
            'lng': -79.0257381,
          },
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Selecciona tu ciudad en Perú',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: ink,
                    ),
                  ),
                ),
                for (final c in cities)
                  ListTile(
                    leading: const Icon(Icons.location_on, color: brandPrimary),
                    title: Text(
                      c['name'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    subtitle: Text(
                      c['desc'] as String,
                      style: const TextStyle(color: muted),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      _jumpToCity(
                        c['name'] as String,
                        LatLng(c['lat'] as double, c['lng'] as double),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: widget.saveToAccount ? 'Agregar dirección' : 'Tu ubicación en Perú',
    nav: false,
    brandHeader: true,
    footer: ActionButton(
      key: const Key('location-confirm-button'),
      widget.saveToAccount ? 'Guardar dirección' : 'Confirmar ubicación',
      busy: busy || resolving,
      onPressed: candidate && address.text.trim().isNotEmpty && !resolving
          ? save
          : null,
      icon: Icons.check_circle_outline,
    ),
    child: Builder(
      builder: (context) {
        final controls = Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppField(
                search,
                'Buscar dirección en Perú',
                key: const Key('location-search-field'),
                focusNode: searchFocus,
                icon: Icons.search,
                onChanged: query,
              ),
              if (predictions.isNotEmpty)
                Material(
                  color: Colors.white,
                  elevation: 4,
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 140),
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      children: [
                        for (final p in predictions)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.location_on_outlined,
                              color: brandPrimary,
                            ),
                            title: Text(
                              string(
                                object(p['structured_formatting'])['main_text'],
                                string(p['description']),
                              ),
                              style: const TextStyle(fontSize: 13),
                            ),
                            subtitle: Text(
                              string(
                                object(
                                  p['structured_formatting'],
                                )['secondary_text'],
                              ),
                              style: const TextStyle(fontSize: 12),
                            ),
                            onTap: () {
                              searchFocus.unfocus();
                              select(p);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              if (locationIssue != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        locationIssue!.message,
                        style: const TextStyle(fontSize: 12, color: ink),
                      ),
                    ),
                    TextButton(
                      onPressed: busy ? null : fixLocationIssue,
                      child: Text(switch (locationIssue!.reason) {
                        LocationFailure.deniedForever => 'Abrir ajustes',
                        LocationFailure.disabled => 'Activar ubicación',
                        _ => 'Reintentar',
                      }),
                    ),
                  ],
                ),
            ],
          ),
        );
        final map = Padding(
          key: const Key('location-map-viewport'),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: !ready
                ? const Center(child: CircularProgressIndicator())
                : buildMap(),
          ),
        );
        final selection = Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: widget.saveToAccount
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppField(
                      address,
                      'Dirección de entrega',
                      onChanged: (_) => setState(() {}),
                    ),
                    AppField(landmark, 'Referencia cercana'),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'PUNTO DE ENTREGA',
                      style: TextStyle(
                        fontSize: 10,
                        color: muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      resolving
                          ? 'Buscando dirección…'
                          : address.text.trim().isNotEmpty
                          ? address.text
                          : 'Mueve el mapa o toca un punto para elegir tu dirección.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ink,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            controls,
            Expanded(child: map),
            selection,
          ],
        );
      },
    ),
  );

  Widget buildMap() => Stack(
    fit: StackFit.expand,
    alignment: Alignment.center,
    children: [
      Listener(
        onPointerMove: (_) {
          if (!candidate) setState(() => candidate = true);
        },
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
            target: center,
            zoom: candidate ? 16 : 5,
          ),
          onMapCreated: (map) {
            controller = map;
          },
          onCameraMove: (camera) {
            if (camera.target == center) return;
            center = camera.target;
            if (candidate && !locating) {
              geocodeVersion++;
              setState(() {
                address.clear();
                postal = null;
              });
            }
          },
          onCameraIdle: () {
            if (!locating) resolve();
          },
          mapToolbarEnabled: false,
          myLocationButtonEnabled: false,
          myLocationEnabled: locationGranted,
          zoomControlsEnabled: false,
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(
              () => EagerGestureRecognizer(),
            ),
          },
          onTap: (point) async {
            geocodeVersion++;
            setState(() {
              center = point;
              candidate = true;
              address.clear();
              postal = null;
            });
            await controller?.animateCamera(CameraUpdate.newLatLng(point));
            await resolve();
          },

          // City catalog entries are not delivery locations. Do not draw them as pins.
        ),
      ),
      if (candidate)
        const IgnorePointer(
          child: Padding(
            padding: EdgeInsets.only(bottom: 40),
            child: Icon(Icons.location_on, size: 48, color: brandPrimary),
          ),
        ),
      if (!candidate)
        Positioned(
          top: 12,
          left: 12,
          child: Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(16),
            color: Colors.white,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _showCityPicker,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.public, color: brandPrimary, size: 18),
                    SizedBox(width: 6),
                    Text(
                      'Perú',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.arrow_drop_down, color: muted, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      Positioned(
        bottom: 14,
        right: 14,
        child: Material(
          color: Colors.white,
          elevation: 3,
          borderRadius: BorderRadius.circular(28),
          child: TextButton.icon(
            onPressed: busy ? null : useCurrent,
            icon: const Icon(Icons.my_location, size: 19),
            label: Text(
              locating ? 'Buscando ubicación…' : 'Usar mi ubicación actual',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ),
      if (resolving || locating)
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: LinearProgressIndicator(),
        ),
    ],
  );
}
