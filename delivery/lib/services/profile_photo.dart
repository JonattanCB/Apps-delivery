import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';

import 'api_service.dart';

class ProfilePhoto {
  const ProfilePhoto(this.bytes, this.filename);
  final Uint8List bytes;
  final String filename;

  static Future<ProfilePhoto> read(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const ApiException('La foto está vacía. Selecciona otra imagen.');
    }
    if (bytes.length > 10 * 1024 * 1024) {
      throw const ApiException('La foto pesa demasiado. El máximo es 10 MB.');
    }
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      // A 640px PNG remains below the usual PHP 2MB upload limit, including
      // photos whose original format or extension differs from its content.
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width * descriptor.height > 20000000) {
        throw StateError('Image too large');
      }
      final scale = math.min(
        1.0,
        640 / math.max(descriptor.width, descriptor.height),
      );
      codec = await descriptor.instantiateCodec(
        targetWidth: math.max(1, (descriptor.width * scale).round()),
        targetHeight: math.max(1, (descriptor.height * scale).round()),
      );
      image = (await codec.getNextFrame()).image;
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('No image data');
      return ProfilePhoto(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        'perfil_${DateTime.now().microsecondsSinceEpoch}.png',
      );
    } catch (_) {
      throw const ApiException(
        'No se pudo leer la foto. Selecciona otra imagen JPG, PNG o WebP.',
      );
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }
}
