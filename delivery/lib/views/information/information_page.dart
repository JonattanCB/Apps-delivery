import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';

export 'legal_page.dart';

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), settings = app.settings;
    return Screen(
      title: 'Ayuda y soporte',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Heading(
            'Estamos para ayudarte',
            subtitle: 'Consulta al equipo de soporte si tienes un problema con tu cuenta o una entrega.',
          ),
          Section(
            child: Column(
              children: [
                if (present(settings['email']))
                  Info(
                    'Correo electrónico',
                    string(settings['email']),
                    icon: Icons.mail_outline,
                    onTap: () => openLink(
                      context,
                      Uri(scheme: 'mailto', path: string(settings['email'])),
                    ),
                  ),
                if (present(settings['phone']))
                  Info(
                    'Llamar a soporte',
                    string(settings['phone']),
                    icon: Icons.phone_outlined,
                    onTap: () => openLink(
                      context,
                      Uri(scheme: 'tel', path: string(settings['phone'])),
                    ),
                  ),
                if (present(settings['whatsapp']))
                  Info(
                    'WhatsApp',
                    'Escribe al equipo de soporte',
                    icon: Icons.chat_outlined,
                    onTap: () => openLink(
                      context,
                      app.config.whatsapp(
                        settings['whatsapp'],
                        'Hola, soy repartidor y necesito ayuda.',
                      ),
                    ),
                  ),
                Info(
                  'Centro de atención',
                  'Ver todos los canales en la web',
                  icon: Icons.support_agent,
                  onTap: () => openLink(
                    context,
                    app.config.site('CONTACT_PATH', 'contact-us'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DeliveryPage extends StatelessWidget {
  const DeliveryPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Gestión de entrega',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Empty(
          'Abre una entrega activa',
          subtitle: 'Encontrarás la ruta, el cliente y los pasos de entrega dentro del pedido.',
          icon: Icons.delivery_dining_outlined,
        ),
        FilledButton(
          onPressed: () => go(context, '/my'),
          child: const Text('Ver mis pedidos'),
        ),
      ],
    ),
  );
}
