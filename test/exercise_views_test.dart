import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/models.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/theme.dart';
import 'package:portulingo/widgets/exercise_views.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('every exercise type renders without overflow on a small screen (light and dark)', (t) async {
    t.view.physicalSize = const Size(720, 1100); // 360 x ~550 logical
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
    final exs = <ExType, Exercise>{};
    for (final l in allLessons.take(6)) {
      for (final e in generateLesson(l, Random(4))) {
        exs.putIfAbsent(e.type, () => e);
      }
    }
    for (var s = 0; s < 40; s++) {
      for (final e in generateLesson(allLessons.first, Random(s))) {
        exs.putIfAbsent(e.type, () => e);
      }
    }
    expect(exs.keys.toSet(), ExType.values.toSet());
    for (final dark in [false, true]) {
      for (final e in exs.values) {
        await t.pumpWidget(MaterialApp(
          theme: buildTheme(dark),
          home: Scaffold(body: Padding(padding: const EdgeInsets.all(20), child: ExerciseView(ex: e, locked: false, verdict: null, onAnswer: (_) {}))),
        ));
        await t.pump(const Duration(milliseconds: 400));
        expect(t.takeException(), isNull, reason: '${e.type} dark=$dark');
      }
    }
    app.dispose();
  });
}
