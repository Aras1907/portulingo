import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/main.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('onboarding then every tab renders (light and dark)', (t) async {
    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
    await t.pumpWidget(const PortulingoApp());
    await t.tap(find.text('GET STARTED'));
    await t.pump(); await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.text('Travel'));
    await t.pump();
    await t.tap(find.text('CONTINUE'));
    await t.pump(); await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.text('New to Portuguese'));
    await t.pump();
    await t.tap(find.text('CONTINUE'));
    await t.pump(); await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.text('CONTINUE'));
    await t.pump(); await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.text('NOT NOW'));
    await t.pump(); await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.text('SKIP FOR NOW'));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 500));
    }
    expect(app.onboarded, true);
    await t.tap(find.byIcon(Icons.close_rounded)); // first lesson opened automatically
    await t.pump(); await t.pump(const Duration(milliseconds: 700));
    await t.tap(find.text('END SESSION'));
    await t.pump(const Duration(milliseconds: 600));
    for (final dark in [false, true]) {
      app.update(() => app.themeMode = dark ? 2 : 1);
      await t.pump(const Duration(milliseconds: 500));
      for (final tab in ['Practice', 'Quests', 'Leagues', 'Profile', 'Learn']) {
        await t.tap(find.text(tab).last);
        await t.pump(const Duration(milliseconds: 500));
      }
    }
    app.dispose();
  });
}
