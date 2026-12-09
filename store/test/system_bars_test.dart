import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/config/system_ui.dart';
import 'package:store/views/widgets/ui.dart';

void main() {
  for (final white in [false, true]) {
    testWidgets(
      'dialog uses actual scrim and restores bars (photo mode: $white)',
      (tester) async {
        final observer = SystemModalObserver();
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme(),
            navigatorObservers: [observer],
            builder: (_, child) =>
                AppSystemFrame(modals: observer, child: child!),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    final restore = white
                        ? requestWhiteSystemBars(context)
                        : () {};
                    await showDialog<void>(
                      context: context,
                      barrierColor: Colors.black54,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Abrir tienda'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Cerrar diálogo'),
                          ),
                        ],
                      ),
                    ).whenComplete(restore);
                  },
                  child: const Text('Abrir diálogo'),
                ),
              ),
            ),
          ),
        );
        Color background(String key) =>
            tester.widget<ColoredBox>(find.byKey(Key(key))).color;
        expect(background('system-status-background'), canvas);
        await tester.tap(find.text('Abrir diálogo'));
        await tester.pumpAndSettle();
        final dimmed = Color.alphaBlend(
          Colors.black54,
          white ? Colors.white : canvas,
        );
        expect(background('system-status-background'), dimmed);
        expect(background('system-navigation-background'), dimmed);
        await tester.tap(find.text('Cerrar diálogo'));
        await tester.pumpAndSettle();
        expect(background('system-status-background'), canvas);
        expect(background('system-navigation-background'), canvas);
        await tester.pumpWidget(const SizedBox.shrink());
        observer.dispose();
      },
    );
  }
}
