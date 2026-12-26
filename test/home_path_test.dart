import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/screens/home.dart';
import 'package:portulingo/sfx.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the path opens at the current lesson and its header names the unit on screen', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => null);
    Sfx.enabled = false;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = .6; // the test font is about twice as wide as Roboto
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final done in [1, 3, 20, 40]) {
      SharedPreferences.setMockInitialValues({'onboarded': true, 'streak': 1, 'last': dayKey(DateTime.now())});
      app = AppState(await SharedPreferences.getInstance());
      app.placeAhead(done);
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: const HomeShell()));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 500));
      }
      expect(find.text('START'), findsOneWidget, reason: 'unit ${done + 1}: current lesson not on screen');
      // This unit's own banner is on screen, so no second copy of its title may float above it.
      final banners = find.text(units[done].title);
      expect(banners, findsOneWidget, reason: 'unit ${done + 1}: title shown twice');
      app.dispose();
    }
    await t.pumpWidget(const SizedBox());
  });
}
