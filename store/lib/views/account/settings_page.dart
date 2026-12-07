import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../app/app_scope.dart';
import '../../controllers/account_controller.dart';
import '../../models/json.dart';
import 'location_page.dart';
import '../widgets/ui.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.shipping = false});
  final bool shipping;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  AccountController? controller;
  bool loaded = false;
  LatLng? point;
  final basic = {
    'name': 'Nombre de la tienda',
    'email': 'Correo electrónico',
    'phone': 'Teléfono',
    'whatsapp': 'WhatsApp',
    'address': 'Dirección',
  };
  final shipping = {
    'fix_km': 'Kilómetros incluidos',
    'fix_amount': 'Costo base',
    'per_km': 'Costo por kilómetro adicional',
    'max_km': 'Radio máximo de entrega (km)',
  };
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (controller != null) return;
    controller = AccountController(AppScope.read(context))
      ..addListener(changed);
    load();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> load() async {
    if (await controller!.load()) {
      final data = controller!.profile;
      for (final key in [...basic.keys, ...shipping.keys]) {
        fields.putIfAbsent(
          key,
          () => TextEditingController(text: string(data[key])),
        );
      }
      if (present(data['lat']) && present(data['lng'])) {
        point = LatLng(number(data['lat']), number(data['lng']));
      }
      if (mounted) setState(() => loaded = true);
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller!;
    final labels = widget.shipping ? shipping : basic;
    return Screen(
      title: widget.shipping ? 'Gastos de envío' : 'Editar tienda',
      child: !loaded
          ? Center(
              child: c.error == null
                  ? const CircularProgressIndicator()
                  : Empty(
                      'No se pudo cargar la información',
                      detail: c.error,
                      action: TextButton(
                        onPressed: load,
                        child: const Text('Reintentar'),
                      ),
                    ),
            )
          : Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Heading(
                    widget.shipping
                        ? 'Configura tus entregas'
                        : 'Información de tu tienda',
                    subtitle: widget.shipping
                        ? 'Los importes se guardan en la configuración de tu tienda.'
                        : 'Mantén tus datos de contacto y dirección al día.',
                  ),
                  for (final field in labels.entries)
                    Entry(
                      fields[field.key]!,
                      field.value,
                      required:
                          !widget.shipping &&
                          [
                            'name',
                            'email',
                            'phone',
                            'address',
                          ].contains(field.key),
                      lines: field.key == 'address' ? 2 : 1,
                      type: widget.shipping
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : field.key == 'email'
                          ? TextInputType.emailAddress
                          : ['phone', 'whatsapp'].contains(field.key)
                          ? TextInputType.phone
                          : TextInputType.text,
                      validator: widget.shipping
                          ? (v) =>
                                v != null &&
                                    v.isNotEmpty &&
                                    (!RegExp(r'^\d+(?:[.,]\d+)?$')
                                            .hasMatch(v.trim()) ||
                                        inputAmount(v) < 0)
                                ? 'Ingresa un número positivo o cero.'
                                : null
                          : null,
                    ),
                  if (!widget.shipping) ...[
                    OutlinedButton.icon(
                      onPressed: c.busy
                          ? null
                          : () async {
                              final chosen = await Navigator.push<LatLng>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LocationPage(initial: point),
                                ),
                              );
                              if (chosen != null && mounted) {
                                setState(() => point = chosen);
                              }
                            },
                      icon: const Icon(Icons.location_on_outlined),
                      label: Text(
                        point == null
                            ? 'Seleccionar ubicación'
                            : 'Cambiar ubicación de recojo',
                      ),
                    ),
                    if (point != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          '${point!.latitude.toStringAsFixed(6)}, ${point!.longitude.toStringAsFixed(6)}',
                          style: const TextStyle(color: muted),
                        ),
                      ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: c.busy
                        ? null
                        : () async {
                            if (!form.currentState!.validate()) return;
                            final data = <String, dynamic>{
                              for (final key in labels.keys)
                                key:
                                    widget.shipping &&
                                        fields[key]!.text.isNotEmpty
                                    ? inputAmount(fields[key]!.text)
                                    : fields[key]!.text.trim(),
                              if (!widget.shipping && point != null)
                                'lat': point!.latitude,
                              if (!widget.shipping && point != null)
                                'lng': point!.longitude,
                            };
                            final ok = await act(
                              context,
                              c,
                              () => c.update(data),
                              success: 'Información actualizada.',
                            );
                            if (ok && context.mounted) Navigator.pop(context);
                          },
                    child: Text(c.busy ? 'Guardando…' : 'Guardar cambios'),
                  ),
                ],
              ),
            ),
    );
  }
}
