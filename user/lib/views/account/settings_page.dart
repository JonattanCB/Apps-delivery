import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with PageActions {
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  @override
  void initState() {
    super.initState();
    for (final key in ['name', 'phone', 'email', 'password']) {
      fields[key] = TextEditingController(
        text: key == 'password' ? '' : string(app.user[key]),
      );
    }
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    await perform(() async {
      final payload = fields.map(
        (key, value) =>
            MapEntry(key, key == 'password' ? value.text : value.text.trim()),
      );
      if (fields['password']!.text.isEmpty) payload.remove('password');
      final response = await app.account.updateInfo(payload);
      if (response['msg'] != 'done') {
        if (mounted) toast(context, response['error']);
        return;
      }
      if (fields['password']!.text.isNotEmpty) {
        final login = await app.auth.login({
          'email': fields['email']!.text.trim(),
          'password': fields['password']!.text,
        });
        if (login['msg'] != 'done') {
          if (mounted) {
            toast(
              context,
              'Datos guardados. Inicia sesión con tu nueva contraseña.',
            );
          }
          return;
        }
      }
      await app.account.userInfo();
      if (mounted) {
        toast(
          context,
          app.label('setting_success', 'Datos actualizados correctamente.'),
        );
        back(context, '/account');
      }
    });
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Gestionar cuenta',
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Heading(
              'Configuración',
              subtitle: 'Actualiza tus datos personales y de contacto',
            ),
            Section(
              child: Column(
                children: [
                  AppField(
                    fields['name']!,
                    'Nombre completo',
                    required: true,
                    icon: Icons.person_outline,
                  ),
                  AppField(
                    fields['phone']!,
                    'Número telefónico',
                    required: true,
                    keyboard: TextInputType.phone,
                    icon: Icons.phone_outlined,
                  ),
                  AppField(
                    fields['email']!,
                    'Correo electrónico',
                    required: true,
                    keyboard: TextInputType.emailAddress,
                    icon: Icons.mail_outline,
                  ),
                  AppField(
                    fields['password']!,
                    'Nueva contraseña (opcional)',
                    password: true,
                    icon: Icons.lock_outline,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ActionButton('Guardar cambios', onPressed: save, busy: busy),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Mantén tus datos de contacto actualizados',
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
