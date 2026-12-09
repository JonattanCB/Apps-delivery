import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/account_controller.dart';
import '../../models/json.dart';
import '../../services/photo_service.dart';
import '../widgets/ui.dart';
import '../widgets/push_preferences.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Mi cuenta',
    tab: 3,
    child: ManagedView(
      create: AccountController.new,
      load: (c) => c.load(),
      builder: (context, c) {
        final app = AppScope.of(context);
        final user = app.user;
        final image = present(user['img_url'])
            ? string(user['img_url'])
            : present(user['img'])
            ? 'upload/store/${user['img']}'
            : '';
        Future<void> photo() async {
          try {
            final file = await PhotoService.choose(context, profile: true);
            if (file == null) return;
            final bytes = await file.readAsBytes();
            if (context.mounted) {
              await act(
                context,
                c,
                () => c.photo(bytes, file.name),
                success: 'Foto actualizada.',
              );
            }
          } catch (e) {
            if (context.mounted) notice(context, e);
          }
        }

        Widget group(String title, List<(IconData, String, String)> options) =>
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Heading(title),
                Section(
                  child: Column(
                    children: [
                      for (final (index, option) in options.indexed) ...[
                        if (index > 0) const Divider(height: 24),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: soft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(option.$1, color: primary, size: 21),
                          ),
                          title: Text(
                            option.$2,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: muted,
                          ),
                          onTap: () => go(context, option.$3),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const Heading(
              'Mi cuenta',
              subtitle: 'Tu información y las herramientas de tu tienda.',
            ),
            Section(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    button: true,
                    label: 'Cambiar foto de la tienda',
                    child: InkWell(
                      onTap: c.busy ? null : photo,
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: soft,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: RemoteImage(
                              app.config.asset(image),
                              size: 68,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: CircleAvatar(
                              radius: 13,
                              backgroundColor: primary,
                              child: Icon(
                                Icons.camera_alt_outlined,
                                color: Theme.of(context).colorScheme.onPrimary,
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          string(user['name'], 'Mi tienda'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: dark,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          string(user['email']),
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                        const SizedBox(height: 10),
                        StatusTag(
                          app.open ? 'Tienda abierta' : 'Tienda cerrada',
                          active: app.open,
                        ),
                        TextButton(
                          onPressed: c.busy ? null : photo,
                          child: const Text('Cambiar foto'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            group('Mi negocio', [
              (Icons.storefront_outlined, 'Datos de la tienda', '/setting'),
              (Icons.schedule, 'Horarios de atención', '/schedule'),
              (Icons.local_shipping_outlined, 'Gastos de envío', '/shipping'),
              (Icons.category_outlined, 'Categorías del catálogo', '/category'),
              (Icons.card_membership_outlined, 'Mi suscripción', '/plan'),
            ]),
            const Heading(
              'Panel web',
              subtitle: 'Accede con tu cuenta de comercio en el navegador.',
            ),
            Section(
              child: Column(
                children: [
                  for (final (icon, name, path) in const [
                    (
                      Icons.account_balance_wallet_outlined,
                      'Liquidaciones',
                      'settlements',
                    ),
                    (Icons.bar_chart_outlined, 'Reporte de ventas', 'report'),
                    (Icons.inventory_2_outlined, 'Inventario', 'item'),
                    (
                      Icons.point_of_sale_outlined,
                      'Registrar venta',
                      'order/add',
                    ),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(icon, color: primary),
                      title: Text(name),
                      trailing: const Icon(
                        Icons.open_in_new,
                        color: muted,
                        size: 18,
                      ),
                      onTap: () =>
                          openLink(context, app.config.storePortalPage(path)),
                    ),
                ],
              ),
            ),
            const Heading('Notificaciones'),
            Section(
              child: PushPreferences(
                available: app.notificationsAvailable,
                enabled: app.notificationsEnabled,
                permitted: app.notificationsPermitted,
                onToggle: app.setNotifications,
                onRefresh: app.refreshNotifications,
              ),
            ),
            group('Seguridad y ayuda', [
              (Icons.lock_outline, 'Cambiar contraseña', '/changepass'),
              (Icons.support_agent_outlined, 'Ayuda y contacto', '/contact'),
            ]),
            group('Información legal', [
              (
                Icons.description_outlined,
                'Términos y condiciones',
                '/legal/terms',
              ),
              (Icons.shield_outlined, 'Aviso de privacidad', '/legal/privacy'),
              (Icons.cookie_outlined, 'Política de cookies', '/legal/cookies'),
            ]),
            TextButton.icon(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/delete-account'),
              icon: const Icon(Icons.delete_forever_outlined),
              label: const Text('Eliminar mi cuenta'),
            ),
            OutlinedButton.icon(
              onPressed: c.busy
                  ? null
                  : () async {
                      if (await confirm(
                            context,
                            'Cerrar sesión',
                            '¿Quieres salir de tu cuenta en este dispositivo?',
                            action: 'Cerrar sesión',
                          ) &&
                          context.mounted) {
                        await app.logout();
                      }
                    },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    ),
  );
}
