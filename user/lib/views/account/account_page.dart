import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:user_app_flutter/app/app_scope.dart';
import 'package:user_app_flutter/views/auth/legal_page.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';
import '../widgets/push_preferences.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> with PageActions {
  @override
  void didPopNext() {
    if (!busy) load();
  }

  Json? user;
  bool photoOptions = false;
  Uint8List? photoPreview;
  @override
  void initState() {
    super.initState();
    user = app.user.isEmpty ? null : app.user;
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() => perform(() async {
    if (!app.storage.authenticated) {
      if (mounted) go(context, '/login', root: true);
      return;
    }
    final response = await app.account.userInfo();
    if (response['data'] is Map && object(response['data']).isNotEmpty) {
      user = object(response['data']);
    }
  });
  Future<void> photo(ImageSource source) => perform(() async {
    if (source == ImageSource.camera &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        if (!mounted) return;
        if (permission.isPermanentlyDenied) {
          if (await confirm(
            context,
            'Permiso de cámara',
            'Permite el acceso a la cámara desde los ajustes del dispositivo para tomar tu foto de perfil.',
            action: 'Abrir ajustes',
          )) {
            await openAppSettings();
          }
        } else {
          toast(
            context,
            'No se abrió la cámara porque no diste permiso. Puedes elegir una foto de la galería.',
          );
        }
        return;
      }
    }
    if (!mounted) return;
    final allowed = await confirm(
      context,
      source == ImageSource.camera
          ? 'Tomar foto de perfil'
          : 'Elegir foto de perfil',
      source == ImageSource.camera
          ? 'Se abrirá la cámara. Solo se subirá la foto que confirmes para tu perfil.'
          : 'Selecciona una imagen en el selector del sistema. Solo se subirá la foto que elijas para tu perfil.',
      action: 'Continuar',
    );
    if (!allowed || !mounted) return;
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 720,
      maxHeight: 720,
      imageQuality: 75,
      requestFullMetadata: false,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final previousPreview = photoPreview;
    if (!mounted) return;
    setState(() => photoPreview = bytes);
    Json response;
    try {
      response = await app.account.updateProfilePhoto(bytes, file.name);
      if (response['success'] == false ||
          response['data'] == false ||
          response['data'] == 'error') {
        throw Exception(
          string(response['message'], 'No se pudo actualizar la foto.'),
        );
      }
    } catch (_) {
      if (mounted) setState(() => photoPreview = previousPreview);
      rethrow;
    }
    final data = response['res'] ?? response['user'];
    if (data is Map) {
      user = object(data);
    } else if (present(response['file_name']) ||
        present(response['image_url'])) {
      user = {
        ...?user,
        'image': response['file_name'] ?? user?['image'],
        'image_url': response['image_url'],
      };
    } else {
      user = object((await app.account.userInfo())['data']);
    }
    final oldUrl = string(app.user['image_url']);
    if (oldUrl.isNotEmpty) {
      await NetworkImage(app.config.assetUrl(oldUrl)).evict();
    }
    await app.storage.setJson('user_data', user);
    photoOptions = false;
    if (mounted) toast(context, 'Foto actualizada correctamente.');
  });
  Future<void> logout() => perform(() async {
    await app.logout();
    if (mounted) go(context, '/home', root: true);
  });
  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final name = string(user?['name']);
    final image =
        user?['image_url'] ??
        (present(user?['image']) ? 'upload/user/${user!['image']}' : null);
    return AppPage(
      title: 'Mi Perfil',
      child: user == null
          ? busy
                ? const Center(child: CircularProgressIndicator())
                : LoadError(error ?? 'No se pudo cargar el perfil.', load)
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Section(
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () =>
                              setState(() => photoOptions = !photoOptions),
                          child: Stack(
                            children: [
                              if (photoPreview != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(28),
                                  child: Image.memory(
                                    photoPreview!,
                                    width: 78,
                                    height: 78,
                                    fit: BoxFit.cover,
                                    cacheWidth: 234,
                                    gaplessPlayback: true,
                                  ),
                                )
                              else if (image != null)
                                AppImage(
                                  image,
                                  width: 78,
                                  height: 78,
                                  radius: 28,
                                  fallback: 'upload/default/userdefault.png',
                                )
                              else
                                CircleAvatar(
                                  radius: 39,
                                  backgroundColor: const Color(0xFFEFF7D5),
                                  child: Text(
                                    name.isEmpty ? 'U' : name[0].toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 30,
                                      color: brandPrimary,
                                    ),
                                  ),
                                ),
                              const Positioned(
                                bottom: 0,
                                right: 0,
                                child: CircleAvatar(
                                  radius: 13,
                                  backgroundColor: brandPrimary,
                                  child: Icon(
                                    Icons.camera_alt_outlined,
                                    color: Colors.white,
                                    size: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                string(user!['email']),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: muted,
                                ),
                              ),
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(
                                        () => photoOptions = !photoOptions,
                                      ),
                                child: const Text('Cambiar foto'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (busy) const LinearProgressIndicator(),
                  if (photoOptions)
                    Section(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Heading(
                            'Actualizar foto',
                            subtitle: 'Elige una opción para cambiar tu imagen de perfil.',
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: busy
                                      ? null
                                      : () => photo(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_outlined),
                                  label: const Text('Tomar foto'),
                                ),
                              ),
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: busy
                                      ? null
                                      : () => photo(ImageSource.gallery),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                  ),
                                  label: const Text('Galería'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      shortcut('Pedidos', Icons.receipt_long_outlined, '/my'),
                      const SizedBox(width: 12),
                      shortcut('Ayuda', Icons.support_agent, '/contact'),
                      const SizedBox(width: 12),
                      shortcut('Ajustes', Icons.person_outline, '/setting'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Heading('Mis pedidos', size: 20),
                  Section(
                    child: Column(
                      children: [
                        menu(
                          'Pedidos en curso',
                          Icons.list_alt,
                          '/my?type=running',
                        ),
                        const Divider(),
                        menu(
                          'Historial de pedidos',
                          Icons.shopping_bag_outlined,
                          '/my?type=history',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Heading('Notificaciones', size: 20),
                  Section(
                    child: PushPreferences(
                      available: app.notificationsAvailable,
                      enabled: app.notificationsEnabled,
                      permitted: app.notificationsPermitted,
                      onToggle: app.setNotifications,
                      onRefresh: app.refreshNotifications,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Heading('Configuración', size: 20),
                  Section(
                    child: menu(
                      'Gestionar cuenta',
                      Icons.settings_outlined,
                      '/setting',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Heading('Ayuda y soporte', size: 20),
                  Section(
                    child: Column(
                      children: [
                        menu('Sobre nosotros', Icons.info_outline, '/about'),
                        const Divider(),
                        menu(
                          'Soporte Técnico',
                          Icons.chat_bubble_outline,
                          '/contact',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ActionButton(
                    'Cerrar sesión',
                    icon: Icons.logout,
                    onPressed: logout,
                    busy: busy,
                  ),
                  const SizedBox(height: 20),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/delete-account'),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('Eliminar mi cuenta'),
                  ),
                  const LegalLinks(),
                  FutureBuilder<PackageInfo>(
                    future: PackageInfo.fromPlatform(),
                    builder: (context, snapshot) => Center(
                      child: Text(
                        snapshot.hasData
                            ? 'D’todo! v${snapshot.data!.version} (${snapshot.data!.buildNumber})'
                            : 'D’todo! Delivery Huancayo',
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget menu(String label, IconData icon, String route) => InfoRow(
    label,
    '',
    icon: icon,
    onTap: () async {
      await Navigator.pushNamed(context, route);
      // didPopNext refreshes the profile after returning.
    },
  );
  Widget shortcut(String label, IconData icon, String route) => Expanded(
    child: Section(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
      onTap: () => go(context, route),
      child: Column(
        children: [
          Icon(icon, color: brandPrimary),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}
