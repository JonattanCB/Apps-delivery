import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/account_controller.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      phone = TextEditingController(),
      email = TextEditingController(),
      vehicle = TextEditingController();
  AccountController? controller;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (controller != null) return;
    final app = AppScope.read(context);
    controller = AccountController(app)..addListener(changed);
    name.text = string(app.user['name']);
    phone.text = string(app.user['phone']);
    email.text = string(app.user['email']);
    vehicle.text = string(app.user['v_type']);
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [name, phone, email, vehicle]) {
      c.dispose();
    }
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Gestionar cuenta',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Heading(
          'Tus datos personales',
          subtitle: 'Mantén tu información de contacto actualizada.',
        ),
        Form(
          key: form,
          child: Column(
            children: [
              Entry(name, 'Nombre completo', required: true),
              Entry(
                phone,
                'Teléfono',
                required: true,
                type: TextInputType.phone,
              ),
              Entry(
                email,
                'Correo electrónico',
                required: true,
                type: TextInputType.emailAddress,
              ),
              Entry(vehicle, 'Tipo de vehículo'),
              FilledButton(
                onPressed: controller!.busy
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        if (await act(
                              context,
                              controller!,
                              () => controller!.update({
                                'name': name.text.trim(),
                                'phone': phone.text.trim(),
                                'email': email.text.trim(),
                                'v_type': vehicle.text.trim(),
                              }),
                              success: 'Datos actualizados.',
                            ) &&
                            context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                child: const Text('Guardar cambios'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
