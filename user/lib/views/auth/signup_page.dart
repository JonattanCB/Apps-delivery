import 'dart:async';

import 'package:flutter/material.dart';
import 'package:user_app_flutter/views/auth/legal_page.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});
  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> with PageActions {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      phone = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      referral = TextEditingController(),
      code = TextEditingController();
  bool accepted = false;
  String? country, otp, userId, sentTo;
  @override
  void initState() {
    super.initState();
    final countries = rows(app.storage.json('country'));
    country = countries.firstOrNull?['code']?.toString();
    final lat = number(app.storage.get('current_lat')),
        lng = number(app.storage.get('current_lng'));
    final preferred = lat > 14.5 && lat < 32.7 && lng > -118.4 && lng < -86.7
        ? '52'
        : lat > -18.4 && lat < 0 && lng > -81.4 && lng < -68.6
        ? '51'
        : country;
    if (countries.any((c) => string(c['code']) == preferred)) {
      country = preferred;
    }
  }

  @override
  void dispose() {
    for (final c in [name, phone, email, password, referral, code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || (!accepted && otp == null)) return;
    await perform(() async {
      Json response;
      if (otp != null) {
        if (code.text != otp) {
          toast(context, 'Por favor ingresa un código OTP válido');
          return;
        }
        response = await app.auth.verifyUser(userId);
      } else {
        response = await app.auth.signup({
          'name': name.text.trim(),
          'phone': phone.text,
          'country': country,
          'email': email.text.trim(),
          'password': password.text,
          if (referral.text.trim().isNotEmpty) 'rcode': referral.text.trim(),
        });
        if (response['msg'] != 'done') {
          if (mounted) {
            toast(
              context,
              response['error'] ?? 'No se pudo enviar el registro.',
            );
          }
          return;
        }
        if (number(response['otp']) > 0) {
          if (mounted) {
            setState(() {
              otp = string(response['otp']);
              userId = string(object(response['user'])['id']);
              sentTo = truth(response['codeSent']) ? email.text : phone.text;
            });
          }
          return;
        }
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
    final countries = rows(app.storage.json('country'));
    return AppPage(
      title: 'Crear Cuenta',
      nav: false,
      brandHeader: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Heading(
                otp != null
                    ? (string(app.settings['verify_type']) == '3'
                          ? 'Verifica tu correo'
                          : 'Verifica tu teléfono')
                    : 'Crear Cuenta',
                subtitle: otp != null
                    ? 'Código de verificación enviado a $sentTo'
                    : 'Regístrate gratis para empezar',
              ),
              if (otp == null) ...[
                AppField(name, 'Nombre completo', required: true),
                if (countries.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: country,
                      decoration: const InputDecoration(labelText: 'País'),
                      items: countries
                          .map(
                            (c) => DropdownMenuItem(
                              value: string(c['code']),
                              child: Text('${countryName(c)} (+${c['code']})'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => country = value),
                    ),
                  ),
                AppField(
                  phone,
                  'Teléfono',
                  required: true,
                  keyboard: TextInputType.phone,
                  maxLength: 12,
                  onChanged: (value) {
                    final sorted = [...countries]
                      ..sort(
                        (a, b) =>
                            string(b['code']).length
                                .compareTo(string(a['code']).length),
                      );
                    final clean = value.replaceAll(RegExp(r'\D'), '');
                    final match = sorted
                        .where((c) => clean.startsWith(string(c['code'])))
                        .firstOrNull;
                    if (match != null) {
                      setState(() => country = string(match['code']));
                    }
                  },
                ),
                AppField(
                  email,
                  'Correo electrónico',
                  required: true,
                  keyboard: TextInputType.emailAddress,
                ),
                AppField(
                  referral,
                  'Código de referencia (opcional)',
                  autocorrect: false,
                  enableSuggestions: false,
                ),
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Ingresa el código de invitación de otro usuario. Si no tienes uno, deja este campo vacío.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ),
                AppField(
                  password,
                  'Contraseña',
                  password: true,
                  required: true,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: accepted,
                        semanticLabel: 'Acepto los términos y condiciones',
                        onChanged: (value) =>
                            setState(() => accepted = value ?? false),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: () =>
                                    setState(() => accepted = !accepted),
                                child: const Text(
                                  'Acepto los',
                                  style: TextStyle(fontSize: 14),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  alignment: Alignment.centerLeft,
                                  minimumSize: const Size(0, 40),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => showLegal(
                                  context,
                                  'Términos y Condiciones',
                                  'terms',
                                ),
                                child: const Text(
                                  'Términos y condiciones',
                                  style: TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else
                AppField(
                  code,
                  'Ingresa el código OTP',
                  required: true,
                  keyboard: TextInputType.number,
                  maxLength: 4,
                ),
              ActionButton(
                otp == null ? 'Registrarse' : 'Verificar',
                onPressed: accepted || otp != null ? submit : null,
                busy: busy,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String countryName(Json country) =>
      const {
        '52': 'México',
        '51': 'Perú',
        '1': 'USA/Canada',
        '34': 'España',
        '57': 'Colombia',
        '54': 'Argentina',
        '56': 'Chile',
        '593': 'Ecuador',
        '502': 'Guatemala',
        '503': 'El Salvador',
        '504': 'Honduras',
        '505': 'Nicaragua',
        '506': 'Costa Rica',
        '507': 'Panamá',
        '58': 'Venezuela',
        '591': 'Bolivia',
        '595': 'Paraguay',
        '598': 'Uruguay',
      }[string(country['code'])] ??
      string(country['name'], 'País');
}
