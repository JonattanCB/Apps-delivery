import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../app/app_scope.dart';
import '../../controllers/auth_controller.dart';
import '../account/location_page.dart';
import '../widgets/ui.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});
  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController(),
      address = TextEditingController(),
      password = TextEditingController(),
      repeat = TextEditingController();
  AuthController? controller;
  LatLng? point;
  bool registered = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    controller ??= AuthController(AppScope.read(context))..addListener(changed);
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [name, email, phone, address, password, repeat]) {
      c.dispose();
    }
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Registrar tienda',
    child: registered
        ? ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 48),
              const Empty(
                'Tu tienda fue registrada',
                detail: 'La cuenta está pendiente de activación. Contacta a soporte si necesitas ayuda.',
                icon: Icons.task_alt,
              ),
              FilledButton(
                onPressed: () => go(context, '/login', root: true),
                child: const Text('Volver al acceso'),
              ),
              TextButton(
                onPressed: () => go(context, '/contact'),
                child: const Text('Contactar a soporte'),
              ),
            ],
          )
        : Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Heading(
                  'Empieza a vender con D’todo!',
                  subtitle: 'Completa los datos de tu negocio. La cuenta se revisará antes de habilitarse.',
                ),
                Entry(name, 'Nombre de la tienda', required: true),
                Entry(
                  email,
                  'Correo electrónico',
                  required: true,
                  type: TextInputType.emailAddress,
                  validator: (v) =>
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                          .hasMatch((v ?? '').trim())
                      ? null
                      : 'Ingresa un correo válido.',
                ),
                Entry(
                  phone,
                  'Teléfono',
                  required: true,
                  type: TextInputType.phone,
                ),
                Entry(
                  address,
                  'Dirección de la tienda',
                  required: true,
                  lines: 2,
                ),
                OutlinedButton.icon(
                  onPressed: controller!.busy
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
                        ? 'Ubicar tienda en el mapa'
                        : 'Ubicación seleccionada',
                  ),
                ),
                const SizedBox(height: 16),
                Entry(
                  password,
                  'Contraseña',
                  secret: true,
                  validator: (v) => (v ?? '').length < 8
                      ? 'Usa al menos 8 caracteres.'
                      : null,
                ),
                Entry(
                  repeat,
                  'Repetir contraseña',
                  secret: true,
                  validator: (v) => v != password.text
                      ? 'Las contraseñas no coinciden.'
                      : null,
                ),
                const Text(
                  'El plan y la habilitación se gestionan con el administrador. No se realizará ningún cargo al registrarte.',
                  style: TextStyle(color: muted, height: 1.4),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: controller!.busy
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          final ok = await act(
                            context,
                            controller!,
                            () => controller!.signup({
                              'name': name.text.trim(),
                              'email': email.text.trim(),
                              'phone': phone.text.trim(),
                              'address': address.text.trim(),
                              'password': password.text,
                              if (point != null) 'lat': point!.latitude,
                              if (point != null) 'lng': point!.longitude,
                            }),
                          );
                          if (ok && mounted) {
                            password.clear();
                            repeat.clear();
                            setState(() => registered = true);
                          }
                        },
                  child: Text(
                    controller!.busy ? 'Registrando…' : 'Registrar tienda',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => go(context, '/legal/terms'),
                      child: const Text('Términos'),
                    ),
                    TextButton(
                      onPressed: () => go(context, '/legal/privacy'),
                      child: const Text('Privacidad'),
                    ),
                  ],
                ),
              ],
            ),
          ),
  );
}
