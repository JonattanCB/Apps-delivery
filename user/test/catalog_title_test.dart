import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_app_flutter/app/jalate_app.dart';
import 'package:user_app_flutter/models/json.dart';

import 'fixtures.dart';

class EmptyCategories extends FixtureServer {
  @override
  Json get home => {...super.home, 'category': []};
}

class MissingCategoryNames extends FixtureServer {
  @override
  Json get home => {
    ...super.home,
    'category': [
      {'id': 1, 'name': null, 'title': 'Verduras', 'img': 'assets/gro.png'},
      {'id': 2, 'name': '', 'img': 'assets/res.png'},
    ],
  };
}

void main() {
  testWidgets(
    'El título de categorías se conserva aunque el catálogo esté vacío',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        JalateApp(state: await EmptyCategories().app(), initialRoute: '/home'),
      );
      await tester.pumpAndSettle();
      expect(find.text('¿Qué se te antoja hoy?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('Una categoría sin traducción nunca deja su título vacío', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      JalateApp(
        state: await MissingCategoryNames().app(),
        initialRoute: '/home',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verduras'), findsOneWidget);
    expect(find.text('Categoría'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
