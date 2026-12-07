import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:user_app_flutter/views/widgets/brand_launch.dart';

// Code-rendered platform launch assets, using the same vector and typography as Flutter.
void main() {
  testWidgets('Generate matching startup artwork for customer and courier', (
    tester,
  ) async {
    final font = FontLoader('Plus Jakarta Sans')
      ..addFont(rootBundle.load('assets/fonts/PlusJakartaSans-SemiBold.ttf'));
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await font.load();
    await icons.load();
    final project = Directory.current.path;
    for (final courier in [false, true]) {
      final target = courier
          ? Directory('$project/../delivery_flutter_new').absolute.path
          : project;
      Future<void> render({
        required Widget child,
        required Size size,
        required List<(String, double)> outputs,
      }) async {
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              backgroundColor: Colors.white,
              body: Center(
                child: RepaintBoundary(
                  key: boundaryKey,
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: ColoredBox(
                      color: Colors.white,
                      child: Center(child: child),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        for (final output in outputs) {
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: output.$2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('$target/${output.$1}');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }

      await render(
        child: BrandLaunchContent(courier: courier),
        size: const Size(280, 240),
        outputs: [
          ('assets/brand/launch.png', 3),
          ('android/app/src/main/res/drawable-nodpi/launch_wordmark.png', 3),
          ('web/launch_wordmark.png', 3),
          (
            'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png',
            1,
          ),
          (
            'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png',
            2,
          ),
          (
            'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png',
            3,
          ),
        ],
      );
      await render(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'D’todo!',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: Color(0xFF03451F),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              courier ? 'REPARTIDOR' : 'DELIVERY A TU PUERTA',
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                color: Color(0xFF006B2D),
              ),
            ),
          ],
        ),
        size: const Size(200, 64),
        outputs: [
          ('android/app/src/main/res/drawable-nodpi/launch_caption.png', 3),
        ],
      );
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
