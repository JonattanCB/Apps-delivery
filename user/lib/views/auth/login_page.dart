import 'dart:async';

import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with PageActions {
  final form = GlobalKey<FormState>();
  final identityFocus = FocusNode(debugLabel: 'login-identity');
  final passwordFocus = FocusNode(debugLabel: 'login-password');
  final identity = TextEditingController(), password = TextEditingController();
  @override
  void initState() {
    super.initState();
    if (app.settings.isEmpty) {
      unawaited(perform(() => app.loadLocale(), silent: true));
    }
  }

  @override
  void dispose() {
    identityFocus.dispose();
    passwordFocus.dispose();
    identity.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await perform(() async {
      final phone = ['1', '2'].contains(string(app.settings['verify_type']));
      final response = await app.auth.login({
        phone ? 'phone' : 'email': identity.text.trim(),
        'password': password.text,
      });
      if (response['msg'] != 'done') {
        if (mounted) {
          toast(
            context,
            string(response['error'], 'Correo o contraseña incorrectos'),
          );
        }
        return;
      }
      if (mounted) {
        go(
          context,
          app.storage.has('cart_no') ? '/cart' : '/account',
          root: true,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final phone = ['1', '2'].contains(string(app.settings['verify_type']));
    return AppPage(
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: ColoredBox(
                color: Colors.white,
                child: Column(
                  children: [
                    const RepaintBoundary(child: _LoginHeader()),
                    Transform.translate(
                      // Reserve real layout space above the form; keep the original rounded overlap.
                      offset: const Offset(0, -20),
                      child: Container(
                        key: const Key('login-form-card'),
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(26, 24, 26, 5),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(30),
                          ),
                        ),
                        child: AutofillGroup(
                          child: Form(
                            key: form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'BIENVENIDO DE NUEVO',
                                  style: TextStyle(
                                    color: brandPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Inicia sesión',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 29,
                                    height: 1.2,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.8,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                const Text(
                                  'Accede a tu cuenta para pedir tu comida favorita',
                                  style: TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                AppField(
                                  identity,
                                  phone ? 'Teléfono' : 'Correo electrónico',
                                  required: true,
                                  focusNode: identityFocus,
                                  textInputAction: TextInputAction.next,
                                  onSubmitted: (_) =>
                                      passwordFocus.requestFocus(),
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  keyboard: phone
                                      ? TextInputType.phone
                                      : TextInputType.emailAddress,
                                  icon: phone
                                      ? Icons.phone_outlined
                                      : Icons.mail_outline,
                                ),
                                AppField(
                                  password,
                                  'Contraseña',
                                  focusNode: passwordFocus,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => submit(),
                                  required: true,
                                  password: true,
                                  icon: Icons.lock_outline,
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => go(context, '/forgot'),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      minimumSize: const Size(0, 36),
                                    ),
                                    child: const Text(
                                      '¿La olvidaste?',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                ActionButton(
                                  'Entrar',
                                  onPressed: submit,
                                  busy: busy,
                                  icon: Icons.arrow_forward_rounded,
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    const Text(
                                      '¿No tienes una cuenta?',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => go(context, '/signup'),
                                      child: const Text(
                                        'Regístrate',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(
                                  height: 24,
                                  color: Color(0xFFF6F9F2),
                                ),
                                SizedBox(
                                  width: double.infinity,
                                  child: TextButton.icon(
                                    onPressed: () => openLink(
                                      context,
                                      Uri.parse(app.config.siteUrl)
                                          .resolve('partners/restaurants'),
                                    ),
                                    icon: const Icon(
                                      Icons.storefront_outlined,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'Registrar como comercio o tienda',
                                      style: TextStyle(fontSize: 11),
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
  Widget build(BuildContext context) => Container(
    height: 356,
    width: double.infinity,
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [brandPrimary, brandDark],
      ),
    ),
    child: Stack(
      children: [
        Positioned(
          top: 56,
          left: 0,
          right: 0,
          height: 300,
          child: Stack(
            key: const Key('login-brand-group'),
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: -75,
                right: -40,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .09),
                      width: 35,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -75,
                left: -45,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .05),
                  ),
                ),
              ),
              Positioned(
                top: 32,
                left: 20,
                right: 20,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      key: const Key('login-brand-logo'),
                      width: 92,
                      height: 92,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x26000000),
                            blurRadius: 25,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const AppImage(
                        'assets/brand/logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 13),
                    const Text(
                      'D’todo!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.5,
                      ),
                    ),
                    const Text(
                      'Delivery Huancayo · De todo, a tu puerta',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: brandSoft, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          left: 10,
          child: IconButton(
            tooltip: 'Volver',
            onPressed: () => back(context),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
        ),
      ],
    ),
  );
}
