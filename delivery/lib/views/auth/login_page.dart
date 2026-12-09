import 'package:altoke_design/altoke_design.dart';
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/base_controller.dart';
import '../widgets/ui.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginController extends BaseController {}

class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>(),
      identity = TextEditingController(),
      password = TextEditingController();
  final controller = _LoginController();
  @override
  void initState() {
    super.initState();
    controller.addListener(changed);
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    controller.dispose();
    identity.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final app = AppScope.read(context);
    if (await act(
          context,
          controller,
          () => app.login(identity.text, password.text),
        ) &&
        mounted) {
      go(context, '/home/0', root: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: ColoredBox(
                color: canvas,
                child: Column(
                  children: [
                    const RepaintBoundary(child: _LoginHeader()),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            24,
                            28,
                            24,
                            24 + MediaQuery.paddingOf(context).bottom,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Bienvenido de nuevo',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Ingresa tus datos para comenzar tu jornada.',
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: muted,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Form(
                                key: form,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Entry(
                                      identity,
                                      'Usuario o correo',
                                      required: true,
                                      action: TextInputAction.next,
                                    ),
                                    Entry(
                                      password,
                                      'Contraseña',
                                      required: true,
                                      secret: true,
                                      action: TextInputAction.done,
                                      onSubmit: (_) => submit(),
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: controller.busy
                                            ? null
                                            : () => go(context, '/changepass'),
                                        child: const Text(
                                          'Olvidé mi contraseña',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    FilledButton(
                                      onPressed: controller.busy
                                          ? null
                                          : submit,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (controller.busy) ...[
                                            const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Color(0xFF10130A),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                          ],
                                          Flexible(
                                            child: Text(
                                              controller.busy
                                                  ? 'Ingresando…'
                                                  : 'Iniciar sesión',
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                          if (!controller.busy) ...[
                                            const SizedBox(width: 12),
                                            const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 20,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 28),
                              const Divider(height: 1),
                              const SizedBox(height: 24),
                              const Text(
                                '¿Quieres repartir con Altoke?',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: controller.busy
                                    ? null
                                    : () => openLink(
                                        context,
                                        app.config.site(
                                          'COURIER_REGISTRATION_PATH',
                                          'partners/couriers',
                                        ),
                                      ),
                                icon: const Icon(
                                  Icons.delivery_dining_outlined,
                                ),
                                label: const Text('Quiero ser repartidor'),
                              ),
                              const SizedBox(height: 20),
                              const LegalLinks(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
    child: Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/brand/altoke-hero.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(.5, -.22),
            excludeFromSemantics: true,
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xE8090B08),
                  Color(0xB3121611),
                  Color(0x73090B08),
                ],
              ),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: AltokeWordmark(width: 144, height: 48),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'ACCESO PARA REPARTIDORES',
                    style: TextStyle(
                      color: lime,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tu ruta empieza aquí',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    children: [
      for (final item in const [
        ('Privacidad', 'privacy'),
        ('Términos', 'terms'),
        ('Cookies', 'cookies'),
      ])
        TextButton(
          onPressed: () => go(context, '/legal/${item.$2}'),
          child: Text(item.$1, style: const TextStyle(fontSize: 12)),
        ),
    ],
  );
}
