// Run with: flutter test tool/generate_brand_assets.dart
// Rasterizes the official web SVG for bundled logos and launcher icons.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Generate D’todo brand assets from the official vector', () async {
    final svg = await File('assets/brand/icon.svg').readAsString();
    final picture = await vg.loadPicture(SvgStringLoader(svg), null);
    Future<void> render(
      String path,
      int width,
      int height, {
      bool safeArea = false,
    }) async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      // Opaque lime backgrounds also satisfy iOS launcher requirements.
      canvas.drawColor(const ui.Color(0xFFB7D600), ui.BlendMode.src);
      final side = (width < height ? width : height) * (safeArea ? .76 : 1);
      canvas.translate((width - side) / 2, (height - side) / 2);
      canvas.scale(side / picture.size.width);
      canvas.drawPicture(picture.picture);
      final drawing = recorder.endRecording();
      final image = await drawing.toImage(width, height);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      drawing.dispose();
    }

    for (final path in [
      'assets/brand/logo.png',
      'assets/brand/logo-square.png',
      '../user/src/assets/brand/logo.png',
      '../user/src/assets/brand/logo-square.png',
    ]) {
      await render(path, 512, 512);
    }
    for (final dir in [
      'android/app/src/main/res',
      'ios/Runner/Assets.xcassets/AppIcon.appiconset',
      'macos/Runner/Assets.xcassets/AppIcon.appiconset',
      'web/icons',
      '../user/src/assets/icons',
      '../user/resources/android/icon',
      '../user/resources/ios/icon',
    ]) {
      for (final entity in Directory(dir).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.png')) continue;
        if (dir.startsWith('android/') && !entity.path.contains('/mipmap-')) {
          continue;
        }
        final codec = await ui.instantiateImageCodec(
          await entity.readAsBytes(),
        );
        final frame = await codec.getNextFrame();
        final width = frame.image.width, height = frame.image.height;
        frame.image.dispose();
        codec.dispose();
        await render(entity.path, width, height, safeArea: true);
      }
    }
    await render('web/favicon.png', 32, 32);
    await render('../user/src/assets/icon/favicon.png', 64, 64);
    final wordmark = await vg.loadPicture(
      SvgStringLoader(await File('assets/brand/wordmark.svg').readAsString()),
      null,
    );
    Future<void> renderWordmark(String path, int width) async {
      final height = (width * 11 / 30).round();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Radius.circular(width * .04),
        ),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      final scale = width * .92 / wordmark.size.width;
      canvas.translate(
        width * .04,
        (height - wordmark.size.height * scale) / 2,
      );
      canvas.scale(scale);
      canvas.drawPicture(wordmark.picture);
      final drawing = recorder.endRecording();
      final image = await drawing.toImage(width, height);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      drawing.dispose();
    }

    await renderWordmark(
      'android/app/src/main/res/drawable-nodpi/launch_wordmark.png',
      720,
    );
    await renderWordmark('web/launch_wordmark.png', 720);
    for (final (name, size) in [
      ('LaunchImage.png', 168),
      ('LaunchImage@2x.png', 336),
      ('LaunchImage@3x.png', 504),
    ]) {
      await renderWordmark(
        'ios/Runner/Assets.xcassets/LaunchImage.imageset/$name',
        size * 2,
      );
    }
    wordmark.picture.dispose();
    picture.picture.dispose();
  });
}
