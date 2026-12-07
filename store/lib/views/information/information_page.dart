import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.settings;
    final email = string(s['email']),
        phone = string(s['phone']),
        whatsapp = string(s['whatsapp'] ?? s['phone']);
    return Screen(
      title: 'Ayuda y contacto',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Heading(
            'Estamos para ayudarte',
            subtitle: 'Consulta sobre tu tienda, pedidos o suscripción.',
          ),
          if (present(phone))
            ListTile(
              leading: const Icon(Icons.phone_outlined),
              title: Text(phone),
              subtitle: const Text('Llamar a soporte'),
              onTap: () => openLink(context, Uri(scheme: 'tel', path: phone)),
            ),
          if (present(email))
            ListTile(
              leading: const Icon(Icons.mail_outline),
              title: Text(email),
              onTap: () =>
                  openLink(context, Uri(scheme: 'mailto', path: email)),
            ),
          if (present(whatsapp))
            ListTile(
              leading: const Icon(Icons.chat_outlined),
              title: const Text('Escribir por WhatsApp'),
              onTap: () => openLink(
                context,
                app.config.whatsapp(
                  whatsapp,
                  'Hola, necesito ayuda con mi tienda.',
                ),
              ),
            ),
          ListTile(
            leading: const Icon(Icons.support_agent_outlined),
            title: const Text('Centro de contacto'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => openLink(
              context,
              app.config.site('CONTACT_PATH', 'contact-us'),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Sitio web'),
            onTap: () => openLink(context, Uri.parse(app.config.siteUrl)),
          ),
        ],
      ),
    );
  }
}

class LegalPage extends StatefulWidget {
  const LegalPage({super.key, required this.id});
  final String id;
  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late final id = ['privacy', 'terms', 'cookies'].contains(widget.id)
      ? widget.id
      : 'privacy';
  late final future = rootBundle.loadString('assets/legal/$id.txt');
  @override
  Widget build(BuildContext context) {
    final title = {
      'privacy': 'Aviso de privacidad',
      'terms': 'Términos y condiciones',
      'cookies': 'Política de cookies',
    }[id]!;
    return Screen(
      title: title,
      child: FutureBuilder<String>(
        future: future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Heading(title),
              SelectableText(
                AppScope.read(context).config.legalText(snapshot.data!),
                style: const TextStyle(height: 1.6),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => openLink(
                  context,
                  AppScope.read(context).config.site(
                    '${id.toUpperCase()}_PATH',
                    {
                      'privacy': 'privacy-policy',
                      'terms': 'terms',
                      'cookies': 'politica-cookies',
                    }[id]!,
                  ),
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Consultar versión en el sitio web'),
              ),
            ],
          );
        },
      ),
    );
  }
}
