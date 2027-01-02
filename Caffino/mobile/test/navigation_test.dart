import 'package:flutter/services.dart';
import 'package:caffino/main.dart';
import 'package:caffino/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Back retraces pages and only exits from home', (tester) async {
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
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const Caffino());
    await tester.pump();
    await tester.tap(find.byType(Intro));
    await tester.pump();
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    await tap('Menu');
    await tap('Passport');
    await tester.tap(find.byTooltip('My profile'));
    await tester.pump();
    await back();
    expect(find.text('COFFEE PASSPORT'), findsOneWidget);
    await back();
    expect(find.text('COFFEE MENU'), findsOneWidget);
    await back();
    expect(find.byType(Latte), findsOneWidget);
    expect(
      ModalRoute.of(tester.element(find.byType(Latte)))!.popDisposition,
      RoutePopDisposition.bubble,
    );
    await tap('Bag');
    await tap('Home');
    expect(find.byTooltip('Back'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Signed in profile displays logout, which can be cancelled', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const Caffino());
    await tester.pump();
    await tester.tap(find.byType(Intro));
    await tester.pump();
    final dynamic store = tester.state(find.byType(Store));
    store.applyUser(<String, dynamic>{
      'name': 'Alex',
      'email': 'alex@example.org',
    });
    store.openProfile();
    await tester.pump();
    expect(find.text('alex@example.org'), findsOneWidget);
    await tester.tap(find.text('Log out'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Log out of Caffino?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Alex'), findsOneWidget);
  });
}
