import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/system_ui.dart';
import '../views/widgets/ui.dart';
import 'api_service.dart';

class PhotoService {
  static Future<XFile?> choose(
    BuildContext context, {
    bool profile = false,
  }) async {
    final restoreWhiteBars = requestWhiteSystemBars(context);
    try {
      final source = await appBottomSheet<ImageSource>(
        context,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Heading('Elegir imagen'),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Tomar foto'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Galería'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ],
            ),
          ),
        ),
      );
      if (source == null || !context.mounted) return null;
      if (!await confirm(
            context,
            source == ImageSource.camera
                ? 'Usar la cámara'
                : 'Abrir la galería',
            source == ImageSource.camera
                ? '¿Quieres abrir la cámara? Solo se subirá la foto que confirmes.'
                : 'Selecciona una imagen en el selector del dispositivo. Solo se subirá la que elijas.',
            action: source == ImageSource.camera ? 'Abrir cámara' : 'Continuar',
          ) ||
          !context.mounted) {
        return null;
      }
      if (source == ImageSource.camera &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android) {
        final permission = await Permission.camera.request();
        if (!permission.isGranted) {
          if (permission.isPermanentlyDenied &&
              context.mounted &&
              await confirm(
                context,
                'Permiso de cámara',
                'Permite el acceso a la cámara en los ajustes del dispositivo.',
                action: 'Abrir ajustes',
              )) {
            await openAppSettings();
          }
          return null;
        }
      }
      try {
        return await ImagePicker().pickImage(
          source: source,
          maxWidth: profile ? 720 : 1400,
          maxHeight: profile ? 720 : 1400,
          imageQuality: profile ? 75 : 85,
          requestFullMetadata: false,
        );
      } catch (_) {
        throw const ApiException(
          'No se pudo abrir la cámara o la galería. Revisa los permisos del dispositivo.',
        );
      }
    } finally {
      restoreWhiteBars();
    }
  }
}
