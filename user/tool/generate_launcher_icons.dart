import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// Raster outputs for legacy/Apple/web launchers; Android adaptive layers remain vectors.
// Run from user: flutter test tool/generate_launcher_icons.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Generate full-bleed icons and verify the circular adaptive safe area', () async {
    final source = await File('assets/brand/icon.svg').readAsString();
    final foreground = source.replaceFirst(RegExp(r'<rect\b[^>]*/>'), '');
    final picture = await vg.loadPicture(SvgStringLoader(foreground), null);
    Future<ui.Image> paint(
      int width, {
      bool adaptive = false,
      bool circular = false,
      double fraction = .97,
    }) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      final side = width.toDouble();
      if (!adaptive) {
        if (circular) {
          canvas.drawCircle(
            ui.Offset(side / 2, side / 2),
            side / 2,
            ui.Paint()..color = const ui.Color(0xFFB7D600),
          );
        } else {
          canvas.drawColor(const ui.Color(0xFFB7D600), ui.BlendMode.src);
        }
      }
      final scale = adaptive ? side / 108 * .28 : side / 240 * fraction;
      canvas.translate((side - 240 * scale) / 2, (side - 240 * scale) / 2);
      canvas.scale(scale);
      canvas.drawPicture(picture.picture);
      final drawing = recorder.endRecording();
      final image = await drawing.toImage(width, width);
      drawing.dispose();
      return image;
    }

    Future<void> save(String path, int width, {bool circular = false}) async {
      final image = await paint(
        width,
        circular: circular,
        fraction: path.contains('/web/icons/') && path.contains('maskable')
            ? .84
            : .97,
      );
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    }

    // Verify the actual rendered foreground, not just the outer image dimensions.
    final safe = await paint(432, adaptive: true);
    final pixels = await safe.toByteData(format: ui.ImageByteFormat.rawRgba);
    var maxRadius = 0.0;
    for (var y = 0; y < 432; y++) {
      for (var x = 0; x < 432; x++) {
        if (pixels!.getUint8((y * 432 + x) * 4 + 3) == 0) continue;
        maxRadius = math.max(
          maxRadius,
          math.sqrt(
            math.pow((x + .5) / 4 - 54, 2) + math.pow((y + .5) / 4 - 54, 2),
          ),
        );
      }
    }
    expect(
      maxRadius,
      lessThanOrEqualTo(33),
      reason: 'The logo must fit the circular 66 dp safe zone.',
    );
    safe.dispose();
    for (final project in ['.', '../delivery_flutter_new']) {
      for (final density in const {
        'mdpi': 48,
        'hdpi': 72,
        'xhdpi': 96,
        'xxhdpi': 144,
        'xxxhdpi': 192,
      }.entries) {
        await save(
          '$project/android/app/src/main/res/mipmap-${density.key}/ic_launcher.png',
          density.value,
        );
        await save(
          '$project/android/app/src/main/res/mipmap-${density.key}/ic_launcher_round.png',
          density.value,
          circular: true,
        );
      }
      for (final dir in [
        'ios/Runner/Assets.xcassets/AppIcon.appiconset',
        'macos/Runner/Assets.xcassets/AppIcon.appiconset',
        'web/icons',
      ]) {
        final directory = Directory('$project/$dir');
        if (!directory.existsSync()) continue;
        for (final entry in directory.listSync()) {
          if (entry is! File || !entry.path.endsWith('.png')) continue;
          final codec = await ui.instantiateImageCodec(
            await entry.readAsBytes(),
          );
          final frame = await codec.getNextFrame();
          final width = frame.image.width;
          frame.image.dispose();
          codec.dispose();
          await save(entry.path, width);
        }
      }
      await save('$project/web/favicon.png', 48);
    }
    await save('build/previews/launcher_square.png', 432);
    await save('build/previews/launcher_circle.png', 432, circular: true);
    picture.picture.dispose();
  });
}
