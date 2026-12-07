import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
                                                color: Colors.white,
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
                                '¿Quieres repartir con D’todo?',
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

class _LoginHeader extends StatefulWidget {
  const _LoginHeader();
  @override
  State<_LoginHeader> createState() => _LoginHeaderState();
}

class _LoginHeaderState extends State<_LoginHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      _controller.value = 0.5;
    } else {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
    child: AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final t = _animation.value;
        return Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [dark, primary],
                  ),
                ),
              ),
            ),
            Positioned(
              right: -52 + (t * 10),
              top: -70 - (t * 8),
              child: Transform.scale(
                scale: 1.0 + (t * 0.08),
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: lime.withValues(alpha: .11 + (t * 0.04)),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -10 - (t * 8),
              bottom: -95 + (t * 10),
              child: Transform.scale(
                scale: 1.0 + ((1.0 - t) * 0.07),
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: .08 + ((1.0 - t) * 0.04),
                      ),
                      width: 28,
                    ),
                  ),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: SvgPicture.asset(
                        'assets/brand/wordmark.svg',
                        width: 166,
                        height: 56,
                        semanticsLabel: 'D’todo! Delivery Huancayo',
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: lime,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.delivery_dining_rounded,
                        size: 30,
                        color: dark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'ACCESO PARA REPARTIDORES',
                  style: TextStyle(
                    color: Color(0xFFD9EBA5),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Tu ruta empieza aquí',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Conéctate y lleva D’todo a más puertas.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
