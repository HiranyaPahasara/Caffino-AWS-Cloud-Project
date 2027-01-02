import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:caffino/main.dart';
import 'package:caffino/brand.dart';

void main() {
  test('V5 pricing', () {
    expect(price(item(0)), 650);
    expect(
      price({
        'i': 0,
        's': [1, 1, 1, 0],
      }),
      970,
    );
    expect(total([item(0), item(4)]), 1060);
  });
  testWidgets('Home, latte art and menu fit compact and standard phones', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      for (final f in {
        'Boogaloo': 'Boogaloo',
        'Nunito': 'Nunito_400Regular',
      }.entries) {
        await (FontLoader(
          f.key,
        )..addFont(rootBundle.load('assets/${f.value}.ttf'))).load();
      }
    });
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(320, 650);
    await tester.pumpWidget(const Caffino());
    await tester.pump();
    await tester.tap(find.byType(Intro));
    await tester.pump();
    for (final w in [320.0, 390.0, 428.0]) {
      tester.view.physicalSize = Size(w, 844);
      await tester.pump();
      expect(find.text('VELVET\nLATTE.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.text('Craft yours'));
    await tester.pump();
    expect(find.text('VELVET LATTE'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Menu'));
    await tester.pump();
    expect(find.text('COFFEE MENU'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('BrewAI'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    expect(find.text('BREWAI'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    await tester.tap(find.text('Passport'));
    await tester.pump();
    expect(find.text('COFFEE PASSPORT'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('My profile'));
    await tester.pump();
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
