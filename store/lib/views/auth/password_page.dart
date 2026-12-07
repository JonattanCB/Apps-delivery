import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/account_controller.dart';
import '../../services/api_service.dart';
import '../widgets/ui.dart';

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final email = TextEditingController(),
      otp = TextEditingController(),
      password = TextEditingController(),
      repeat = TextEditingController();
  final form = GlobalKey<FormState>();
  AccountController? controller;
  String? userId;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    controller ??= AccountController(AppScope.read(context))
      ..addListener(changed);
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [email, otp, password, repeat]) {
      c.dispose();
    }
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return Screen(
      title: 'Recuperar contraseña',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Heading(
            'Protege tu cuenta',
            subtitle: 'Te enviaremos un código de verificación a tu correo.',
          ),
          Form(
            key: form,
            child: Column(
              children: [
                Entry(
                  email,
                  'Correo electrónico',
                  required: true,
                  type: TextInputType.emailAddress,
                ),
                if (userId != null) ...[
                  Entry(
                    otp,
                    'Código recibido',
                    required: true,
                    type: TextInputType.number,
                  ),
                  Entry(
                    password,
                    'Nueva contraseña',
                    secret: true,
                    required: true,
                  ),
                  Entry(
                    repeat,
                    'Repetir contraseña',
                    secret: true,
                    required: true,
                  ),
                ],
                FilledButton(
                  onPressed: controller!.busy
                      ? null
                      : () async {
                          if (!form.currentState!.validate()) return;
                          final ok = await act(context, controller!, () async {
                            if (userId == null) {
                              userId = await controller!.requestReset(
                                email.text,
                              );
                            } else {
                              if (password.text != repeat.text) {
                                throw const ApiException(
                                  'Las contraseñas no coinciden.',
                                );
                              }
                              await controller!.reset(
                                userId!,
                                otp.text,
                                password.text,
                              );
                            }
                          });
                          if (!context.mounted) return;
                          if (ok && password.text.isNotEmpty) {
                            notice(
                              context,
                              'Contraseña actualizada. Inicia sesión nuevamente.',
                            );
                            go(context, '/login', root: true);
                          } else {
                            setState(() {});
                            if (ok) {
                              notice(
                                context,
                                'Si el correo está registrado, recibirás un código.',
                              );
                            }
                          }
                        },
                  child: Text(
                    userId == null ? 'Enviar código' : 'Actualizar contraseña',
                  ),
                ),
                if (userId != null)
                  TextButton(
                    onPressed: () async {
                      await act(context, controller!, () async {
                        userId = await controller!.requestReset(email.text);
                      }, success: 'Código solicitado nuevamente.');
                    },
                    child: const Text('Volver a enviar código'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
