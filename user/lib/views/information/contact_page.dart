import 'package:flutter/material.dart';

import '../../app/app_scope.dart';

import '../widgets/app_widgets.dart';

class ContactPage extends StatelessWidget {
  const ContactPage({super.key});
  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Soporte Técnico',
    child: ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const Section(
          child: Column(
            children: [
              Icon(Icons.support_agent, color: brandPrimary, size: 54),
              Heading(
                'Estamos para apoyarte',
                subtitle: '¿Tienes dudas con un pedido o necesitas ayuda técnica? Nuestro equipo está listo.',
              ),
            ],
          ),
        ),
        Section(
          child: InfoRow(
            'Soporte D’todo!',
            'Consulta los canales de atención en nuestra web.',
            icon: Icons.support_agent,
            onTap: () => openLink(
              context,
              Uri.parse(AppScope.read(context).config.siteUrl)
                  .resolve('contact-us'),
            ),
          ),
        ),
        const Section(
          child: InfoRow(
            'Estamos en',
            'Huancayo, Perú',
            icon: Icons.location_on_outlined,
          ),
        ),
        const Section(
          child: InfoRow(
            'Respuesta Inmediata',
            'Atención prioritaria para pedidos activos.',
            icon: Icons.flash_on_outlined,
          ),
        ),
        const Section(
          child: InfoRow(
            'Seguridad Total',
            'Tus datos y transacciones están siempre protegidos.',
            icon: Icons.verified_user_outlined,
          ),
        ),
      ],
    ),
  );
}
