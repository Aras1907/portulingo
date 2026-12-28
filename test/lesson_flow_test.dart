import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/models.dart';
import 'package:portulingo/screens/lesson.dart';
import 'package:portulingo/sfx.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _hard = {ExType.type, ExType.listenType, ExType.tapHear, ExType.speak, ExType.listenPick};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every lesson: max 2 same type in a row, new words introduced before hard formats, distinct emoji', () {
    for (final l in allLessons) {
      for (var s = 0; s < 8; s++) {
        final exs = generateLesson(l, Random(s));
        for (var i = 2; i < exs.length; i++) {
          expect(exs[i].type == exs[i - 1].type && exs[i].type == exs[i - 2].type, false, reason: '${l.id} seed $s at $i');
        }
        final lastIntro = exs.lastIndexWhere((e) => e.intro);
        expect(exs.take(lastIntro + 1).where((e) => _hard.contains(e.type)), isEmpty, reason: '${l.id} seed $s');
        for (final e in exs.where((e) => e.emojiOptions)) {
          expect(e.options.toSet().length, e.options.length);
          expect(e.labels.length, e.options.length);
        }
      }
    }
  });

  testWidgets('first lesson played through correctly reaches the complete screen', (t) async {
    t.view.physicalSize = const Size(1000, 2000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    // TTS has no platform side in tests
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => null);
    Sfx.enabled = false;
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
    final lesson = allLessons.first;
    final exs = generateLesson(lesson, Random(3));
    final xp0 = app.xp;
    expect(app.isUnlocked(allLessons[1].id), false);

    await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: LessonScreen(exercises: exs, lessonId: lesson.id, title: lesson.name)));
    await t.pump(const Duration(milliseconds: 500));

    for (final ex in exs) {
      if (find.text('Lição completa!').evaluate().isNotEmpty) break;
      if (ex.type == ExType.speak) {
        await t.pump(const Duration(milliseconds: 300));
        final b = find.text("CAN'T SPEAK NOW");
        if (b.evaluate().isEmpty) continue; // recognizer unavailable: lesson already dropped it
        await t.tap(b);
        await t.pump(const Duration(milliseconds: 500));
        continue;
      }
      // the prompt sits right under the header, not centred
      final promptTop = t.getTopLeft(find.text(ex.prompt).first).dy;
      expect(promptTop, lessThan(200), reason: '${ex.type} prompt should be top-aligned');
      switch (ex.type) {
        case ExType.pick || ExType.listenPick || ExType.blank || ExType.chat:
          final o = ex.options.firstWhere((o) => ex.answers.any((a) => a.toLowerCase() == o.toLowerCase()));
          final shown = o.startsWith(':') ? ex.labels[ex.options.indexOf(o)] : o; // ":name" is a drawn picture
          await t.tap(find.text(shown).last);
        case ExType.bank || ExType.tapHear:
          final used = <int>{};
          for (final tok in tokens(ex.answers.first)) {
            final i = [for (var k = 0; k < ex.options.length; k++) k].firstWhere((k) => !used.contains(k) && ex.options[k] == tok);
            used.add(i);
            await t.tap(find.byKey(ValueKey('c${i}false')));
            await t.pump(const Duration(milliseconds: 300));
          }
        case ExType.match:
          for (final (pt, en) in ex.pairs) {
            await t.tap(find.text(pt));
            await t.tap(find.text(en));
            await t.pump(const Duration(milliseconds: 100));
          }
          expect(find.text('CHECK'), findsNothing);
          await t.pump(const Duration(milliseconds: 900)); // auto-completes
        case ExType.type || ExType.listenType:
          await t.enterText(find.byType(TextField), ex.answers.first);
        case ExType.speak:
      }
      await t.pump(const Duration(milliseconds: 100));
      if (ex.type != ExType.match) await t.tap(find.text('CHECK'));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.text('CONTINUE'));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 600));
    }
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Lição completa!'), findsOneWidget);
    expect(app.xp, greaterThan(xp0));
    expect(app.isUnlocked(allLessons[1].id), true);
    app.dispose();
  });
}
