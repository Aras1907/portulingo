import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/screens/lesson.dart';
import 'package:portulingo/sfx.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _init() async {
  SharedPreferences.setMockInitialValues({});
  app = AppState(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('known words persist', () async {
    await _init();
    app.markKnown(['olá', 'adeus']);
    app.unmarkKnown(['adeus']);
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList('known'), ['olá']);
    app.known = {};
    app.reload();
    expect(app.isKnown('olá'), true);
    expect(app.isKnown('adeus'), false);
  });

  test('generator skips intros and shortens lessons of known words, keeping invariants', () async {
    await _init();
    final l = allLessons.firstWhere((l) => l.vocab.length >= 4);
    app.markKnown([l.vocab.first.pt]);
    for (var s = 0; s < 8; s++) {
      final exs = generateLesson(l, Random(s));
      expect(exs.where((e) => e.intro && e.key == l.vocab.first.pt), isEmpty);
    }
    app.markKnown(l.vocab.map((v) => v.pt));
    for (final lesson in allLessons) {
      app.markKnown(lesson.vocab.map((v) => v.pt));
      for (var s = 0; s < 4; s++) {
        final exs = generateLesson(lesson, Random(s));
        expect(exs.where((e) => e.intro), isEmpty);
        expect(exs.length, inInclusiveRange(1, 5), reason: lesson.id);
        for (var i = 2; i < exs.length; i++) {
          expect(exs[i].type == exs[i - 1].type && exs[i].type == exs[i - 2].type, false, reason: lesson.id);
        }
      }
    }
  });

  testWidgets('"I KNOW THIS" mid-lesson keeps the lesson finishable', (t) async {
    t.view.physicalSize = const Size(1000, 2000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => null);
    Sfx.enabled = false;
    await _init();
    final lesson = allLessons.first;
    final exs = generateLesson(lesson, Random(3));
    await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: LessonScreen(exercises: exs, lessonId: lesson.id, title: lesson.name)));
    await t.pump(const Duration(milliseconds: 500));
    // knock out every new word via the shortcut until the lesson ends
    for (var i = 0; i < 40 && find.text('Lição completa!').evaluate().isEmpty; i++) {
      final b = find.text('I KNOW THIS');
      if (b.evaluate().isEmpty) break;
      await t.tap(b.last);
      await t.pump(const Duration(milliseconds: 900));
    }
    expect(t.takeException(), isNull);
    expect(app.isKnown(lesson.vocab.first.pt), true);
    await t.pump(const Duration(seconds: 1));
    app.dispose();
  });
}

