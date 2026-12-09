import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AppPage(
      title: 'Menú',
      nav: false,
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Heading(
            string(app.user['name'], 'Altoke'),
            subtitle: string(app.user['phone']),
          ),
          if (!app.storage.authenticated) ...[
            ActionButton(
              'Iniciar Sesión',
              onPressed: () => go(context, '/login'),
            ),
            TextButton(
              onPressed: () => go(context, '/signup'),
              child: const Text('Registrarse'),
            ),
          ],
          for (final row in const [
            ('Inicio', Icons.home_outlined, '/home'),
            ('Pedidos en curso', Icons.receipt_long_outlined, '/done'),
            ('Mi Cuenta', Icons.person_outline, '/account'),
            ('Ubicación', Icons.location_on_outlined, '/city'),
            ('Sobre nosotros', Icons.info_outline, '/about'),
            ('Preguntas Frecuentes', Icons.help_outline, '/faq'),
            ('Contacto', Icons.mail_outline, '/contact'),
          ])
            InfoRow(
              row.$1,
              '',
              icon: row.$2,
              onTap: () => go(
                context,
                row.$3 == '/account' && !app.storage.authenticated
                    ? '/login'
                    : row.$3,
              ),
            ),
          InfoRow(
            'Servicios a domicilio',
            'Ver categorías en la web de Altoke',
            icon: Icons.home_repair_service_outlined,
            onTap: () => openLink(
              context,
              Uri.parse(app.config.siteUrl).resolve('servicios'),
            ),
          ),
          InfoRow(
            'Sumar mi negocio',
            '',
            icon: Icons.storefront_outlined,
            onTap: () => openLink(
              context,
              Uri.parse(app.config.siteUrl).resolve('partners/restaurants'),
            ),
          ),
          if (app.storage.authenticated)
            InfoRow(
              'Cerrar sesión',
              '',
              icon: Icons.logout,
              onTap: () async {
                await app.logout();
                if (context.mounted) go(context, '/home', root: true);
              },
            ),
        ],
      ),
    );
  }
}
