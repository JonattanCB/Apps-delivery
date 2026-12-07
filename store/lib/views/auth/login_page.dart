import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/auth_controller.dart';
import '../widgets/ui.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final identity = TextEditingController(), password = TextEditingController();
  final form = GlobalKey<FormState>();
  AuthController? controller;
  bool visible = false;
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
    identity.dispose();
    password.dispose();
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(28),
            children: [
              const StoreBrand(),
              const SizedBox(height: 32),
              const Heading(
                'Bienvenido a tu tienda',
                subtitle: 'Gestiona tus pedidos, productos y horarios.',
              ),
              Form(
                key: form,
                child: Column(
                  children: [
                    Entry(
                      identity,
                      'Correo, teléfono o ID',
                      required: true,
                      type: TextInputType.emailAddress,
                    ),
                    TextFormField(
                      controller: password,
                      obscureText: !visible,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        suffixIcon: IconButton(
                          tooltip: visible
                              ? 'Ocultar contraseña'
                              : 'Mostrar contraseña',
                          onPressed: () => setState(() => visible = !visible),
                          icon: Icon(
                            visible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (v) =>
                          (v ?? '').isEmpty ? 'Ingresa tu contraseña.' : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => go(context, '/changepass'),
                        child: const Text('Olvidé mi contraseña'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: controller!.busy
                          ? null
                          : () async {
                              if (!form.currentState!.validate()) return;
                              final ok = await act(
                                context,
                                controller!,
                                () => controller!.login(
                                  identity.text,
                                  password.text,
                                ),
                              );
                              if (ok && context.mounted) {
                                password.clear();
                                go(context, '/home', root: true);
                              }
                            },
                      child: Text(
                        controller!.busy ? 'Ingresando…' : 'Iniciar sesión',
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton(
                      onPressed: () => openLink(
                        context,
                        AppScope.read(context).config.registrationUrl,
                      ),
                      child: const Text('Registrar mi tienda o restaurante'),
                    ),
                    TextButton(
                      onPressed: () => openLink(
                        context,
                        AppScope.read(context).config.businessRegistrationUrl,
                      ),
                      child: const Text('Registrar otro negocio'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => go(context, '/legal/privacy'),
                    child: const Text('Privacidad'),
                  ),
                  TextButton(
                    onPressed: () => go(context, '/legal/terms'),
                    child: const Text('Términos'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
