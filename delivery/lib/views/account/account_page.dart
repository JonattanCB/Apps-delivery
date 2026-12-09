import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/account_controller.dart';
import '../../models/json.dart';
import '../../services/photo_service.dart';
import '../../services/profile_photo.dart';
import '../auth/login_page.dart';
import '../widgets/ui.dart';
import '../widgets/push_preferences.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Screen(
      title: 'Mi perfil',
      tab: 3,
      child: ManagedView<AccountController>(
        create: AccountController.new,
        load: (c) => c.load(),
        builder: (context, c) => ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const PageIntro(
              'Mi perfil',
              'Tu información y herramientas de repartidor.',
            ),
            Section(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: soft,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: c.photoPreview != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.memory(
                              c.photoPreview!,
                              width: 76,
                              height: 76,
                              fit: BoxFit.cover,
                              cacheWidth: 228,
                              gaplessPlayback: true,
                            ),
                          )
                        : RemoteImage(
                            app.user['profile_img_url'] ??
                                app.user['image_url'] ??
                                (present(app.user['profile_img'])
                                    ? 'upload/delivery/${app.user['profile_img']}'
                                    : null),
                            size: 76,
                          ),
                  ),
                  const SizedBox(height: 6),
                  Heading(
                    string(app.user['name'], 'Repartidor'),
                    subtitle: string(app.user['email']),
                  ),
                  OutlinedButton.icon(
                    onPressed: c.busy
                        ? null
                        : () async {
                            try {
                              final file = await PhotoService.choose(
                                context,
                                profile: true,
                              );
                              if (file == null || !context.mounted) return;
                              await act(context, c, () async {
                                final photo = await ProfilePhoto.read(file);
                                await c.photo(photo.bytes, photo.filename);
                              }, success: 'Foto actualizada.');
                            } catch (e) {
                              if (context.mounted) notice(context, e);
                            }
                          },
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Cambiar foto'),
                  ),
                  if (c.photoError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      c.photoError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFFFA8A5)),
                    ),
                    TextButton.icon(
                      onPressed: c.busy
                          ? null
                          : () => act(
                              context,
                              c,
                              c.retryPhoto,
                              success: 'Foto actualizada.',
                            ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar guardar foto'),
                    ),
                  ],
                ],
              ),
            ),
            const Heading('Mi actividad'),
            Section(
              child: Column(
                children: [
                  Info(
                    'Mis pedidos',
                    'Entregas en curso e historial',
                    icon: Icons.receipt_long_outlined,
                    onTap: () => go(context, '/my'),
                  ),
                  const Divider(height: 24),
                  Info(
                    'Billetera',
                    'Ganancias, crédito y movimientos',
                    icon: Icons.account_balance_wallet_outlined,
                    onTap: () => go(context, '/earn'),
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
            const Heading('Mi cuenta'),
            Section(
              child: Column(
                children: [
                  Info(
                    'Gestionar datos',
                    'Nombre, teléfono y vehículo',
                    icon: Icons.manage_accounts_outlined,
                    onTap: () => go(context, '/setting'),
                  ),
                  const Divider(height: 24),
                  Info(
                    'Cambiar contraseña',
                    'Verificar con un código enviado a tu correo',
                    icon: Icons.lock_outline,
                    onTap: () => go(context, '/changepass'),
                  ),
                  const Divider(height: 24),
                  Info(
                    'Ayuda y soporte',
                    'Comunícate con nosotros',
                    icon: Icons.support_agent,
                    onTap: () => go(context, '/contact'),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/delete-account'),
              icon: const Icon(Icons.delete_forever_outlined),
              label: const Text('Eliminar mi cuenta'),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFFFA8A5),
                backgroundColor: const Color(0xFF312124),
                side: const BorderSide(color: Color(0xFF644047)),
              ),
              onPressed: c.busy
                  ? null
                  : () async {
                      if (!await confirm(
                        context,
                        'Cerrar sesión',
                        'Te desconectaremos para que no recibas nuevos pedidos.',
                      )) {
                        return;
                      }
                      if (!context.mounted) return;
                      if (await act(context, c, app.logout) &&
                          context.mounted) {
                        go(context, '/login', root: true);
                      }
                    },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
            const SizedBox(height: 16),
            const LegalLinks(),
          ],
        ),
      ),
    );
  }
}
