import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:caffino/main.dart';
import 'package:caffino/brand.dart';
import 'dart:ui';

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
  });
}
