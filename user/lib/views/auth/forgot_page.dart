import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class ForgotPage extends StatefulWidget {
  const ForgotPage({super.key});
  @override
  State<ForgotPage> createState() => _ForgotPageState();
}

class _ForgotPageState extends State<ForgotPage> with PageActions {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      otp = TextEditingController(),
      password = TextEditingController(),
      repeat = TextEditingController();
  String? userId;
  bool newPassword = false;
  @override
  void dispose() {
    for (final c in [email, otp, password, repeat]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit({bool resend = false}) async {
    if (!resend && !form.currentState!.validate()) return;
    await perform(() async {
      Json response;
      if (userId == null || resend) {
        response = await app.auth.forgot({'email': email.text.trim()});
        if (response['msg'] != 'error') {
          userId = string(response['user_id']);
          if (mounted) toast(context, 'Código de verificación enviado.');
        }
      } else if (!newPassword) {
        response = await app.auth.verify({'otp': otp.text, 'user_id': userId});
        if (response['msg'] != 'error') {
          userId = string(response['user_id']);
          newPassword = true;
        }
      } else {
        if (password.text != repeat.text) {
          toast(context, 'Las contraseñas no coinciden.');
          return;
        }
        response = await app.auth.updatePassword({
          'password': password.text,
          'user_id': userId,
        });
        if (response['msg'] != 'error' && mounted) {
          toast(context, 'Contraseña actualizada correctamente.');
          go(context, '/login', root: true);
        }
      }
      if (response['msg'] == 'error' && mounted) {
        toast(context, response['error']);
      }
    });
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Recuperar contraseña',
    nav: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: form,
        child: Column(
          children: [
            Heading(
              newPassword
                  ? 'Nueva contraseña'
                  : userId == null
                  ? '¿Olvidaste tu contraseña?'
                  : 'Verifica tu cuenta',
            ),
            if (userId == null)
              AppField(
                email,
                'Correo electrónico',
                required: true,
                keyboard: TextInputType.emailAddress,
              )
            else if (!newPassword) ...[
              AppField(
                otp,
                'Código OTP',
                required: true,
                keyboard: TextInputType.number,
              ),
              TextButton(
                onPressed: busy ? null : () => submit(resend: true),
                child: const Text('Reenviar código'),
              ),
            ] else ...[
              AppField(
                password,
                'Nueva contraseña',
                required: true,
                password: true,
              ),
              AppField(
                repeat,
                'Confirmar contraseña',
                required: true,
                password: true,
              ),
            ],
            ActionButton(
              newPassword ? 'Guardar contraseña' : 'Continuar',
              onPressed: submit,
              busy: busy,
            ),
          ],
        ),
      ),
    ),
  );
}
