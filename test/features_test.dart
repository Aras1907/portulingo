import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/data/stories.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/models.dart';
import 'package:portulingo/screens/complete.dart';
import 'package:portulingo/screens/flashcards.dart';
import 'package:portulingo/screens/lesson.dart';
import 'package:portulingo/screens/settings.dart';
import 'package:portulingo/screens/shop.dart';
import 'package:portulingo/screens/sounds.dart';
import 'package:portulingo/screens/story_player.dart';
import 'package:portulingo/sfx.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/state/story_progress.dart';
import 'package:portulingo/theme.dart';
import 'package:portulingo/widgets/picture.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every way of studying, played to the end through the real screens.

Future<void> _start(WidgetTester t) async {
  t.view.physicalSize = const Size(1000, 2200);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => null);
  Sfx.enabled = false;
  SharedPreferences.setMockInitialValues({'onboarded': true});
  app = AppState(await SharedPreferences.getInstance());
}

Future<void> _show(WidgetTester t, Widget w) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: w));
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> _wait(WidgetTester t, [int ms = 600]) async {
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(Duration(milliseconds: ms));
}

/// Answers every exercise correctly until the complete screen appears.
Future<void> _play(WidgetTester t, String name, List<Exercise> exs, {String? lessonId, LessonMode mode = LessonMode.normal, bool review = false}) async {
  expect(exs, isNotEmpty, reason: name);
  await _show(t, LessonScreen(exercises: [...exs], lessonId: lessonId, title: name, mode: mode, review: review));
  for (final ex in exs) {
    if (find.byType(CompleteScreen).evaluate().isNotEmpty) break;
    final why = '$name: ${ex.type.name} ${ex.key}';
    if (ex.type == ExType.speak) {
      final skip = find.text("CAN'T SPEAK NOW");
      if (skip.evaluate().isNotEmpty) {
        await t.ensureVisible(skip);
        await t.tap(skip);
        await _wait(t);
      }
      continue;
    }
    switch (ex.type) {
      case ExType.pick || ExType.listenPick || ExType.blank || ExType.chat:
        final o = ex.options.firstWhere((o) => ex.answers.any((a) => a.toLowerCase() == o.toLowerCase()));
        final tile = ex.emojiOptions ? find.byWidgetPredicate((w) => w is Picture && w.picture == o) : find.text(o);
        await t.ensureVisible(tile.last);
        await t.tap(tile.last);
      case ExType.bank || ExType.tapHear:
        final used = <int>{};
        for (final tok in tokens(ex.answers.first)) {
          final i = [for (var k = 0; k < ex.options.length; k++) k].firstWhere((k) => !used.contains(k) && ex.options[k] == tok);
          used.add(i);
          await t.ensureVisible(find.byKey(ValueKey('c${i}false')));
          await t.tap(find.byKey(ValueKey('c${i}false')));
          await t.pump(const Duration(milliseconds: 300));
        }
      case ExType.match:
        for (final (pt, en) in ex.pairs) {
          await t.tap(find.text(pt));
          await t.tap(find.text(en));
          await t.pump(const Duration(milliseconds: 100));
        }
        await t.pump(const Duration(milliseconds: 900));
      case ExType.type || ExType.listenType:
        await t.enterText(find.byType(TextField), ex.answers.first);
      case ExType.speak:
    }
    await t.pump(const Duration(milliseconds: 100));
    if (ex.type != ExType.match) await t.tap(find.text('CHECK'));
    await _wait(t, 400);
    expect(find.text('CONTINUE'), findsOneWidget, reason: why);
    await t.tap(find.text('CONTINUE'));
    await _wait(t);
    expect(t.takeException(), isNull, reason: why);
  }
  await _wait(t, 1500);
  expect(find.byType(CompleteScreen), findsOneWidget, reason: '$name did not finish');
  expect(t.takeException(), isNull, reason: name);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('lessons, reviews, tests and practice sessions can all be finished', (t) async {
    await _start(t);
    final r = Random(5);
    app.placeAhead(3);
    final lesson = units[3].lessons.first;
    await _play(t, 'lesson', generateLesson(lesson, r), lessonId: lesson.id);
    expect(app.isDone(lesson.id), isTrue);
    await _play(t, 'unit review', generateUnitReview(0, r), lessonId: 'cp0', mode: LessonMode.checkpoint);
    await _play(t, 'legendary', generateUnitReview(0, r, true), lessonId: 'leg0', mode: LessonMode.legendary);
    await _play(t, 'jump test', generateJumpTest(5, r), mode: LessonMode.jump);
    final (v, s) = poolUpTo(lesson);
    await _play(t, 'practice', generatePractice([v.first.pt, s.first.pt.first], v, s, r));
    await _play(t, 'listening', generateListeningPractice(r));
    await _play(t, 'speaking', generateSpeakingPractice(r));
    final words = [for (final k in app.reviewWords(early: true)) app.deck[k]!];
    await _play(t, 'daily review', generateReview(words, app.deck.values.toList(), s, stability: (w) => app.srs[w.pt]?.stability ?? 0, rng: r), review: true);
    app.dispose();
  });

  testWidgets('all listening and writing modes on all four levels', (t) async {
    await _start(t);
    for (final level in ['A1', 'A2', 'B1', 'B2']) {
      for (final m in LTMode.values) {
        await _play(t, '$level ${m.name}', generateListenTypeSession(m, level, Random(7)));
      }
    }
    app.dispose();
  });

  testWidgets('every story can be read to the end', (t) async {
    await _start(t);
    for (final s in stories) {
      await _show(t, StoryPlayer(story: s));
      for (var step = 0; step < 80 && find.text('CONTINUE').evaluate().length + find.text('FINISH').evaluate().length > 0; step++) {
        await _wait(t, 1000); // the list scrolls to the newest line or question by itself
        for (final q in s.questions) {
          final right = find.text(q.options[q.correct]).hitTestable();
          if (find.text(q.prompt).evaluate().isNotEmpty && right.evaluate().isNotEmpty) {
            await t.tap(right.last);
            await _wait(t, 1000);
          }
        }
        final finish = find.text('FINISH');
        final next = finish.evaluate().isNotEmpty ? finish : find.text('CONTINUE');
        await t.tap(next.last);
        await _wait(t, 800);
        expect(t.takeException(), isNull, reason: s.id);
        if (storyProgress.isDone(s.id)) break;
      }
      await t.pump(const Duration(seconds: 2));
      expect(storyProgress.isDone(s.id), isTrue, reason: '${s.id} was not finished');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    }
    app.dispose();
  });

  testWidgets('flashcards: swiping and typing', (t) async {
    for (final typed in [false, true]) {
      await _start(t); // a fresh learner: one round uses up the day's new cards
      app.placeAhead(2);
      await _show(t, const FlashcardsScreen());
      await t.tap(find.text(typed ? 'Escrever' : 'Deslizar').first);
      await _wait(t);
      await _wait(t);
      var turns = 0;
      while (find.byType(CompleteScreen).evaluate().isEmpty && turns++ < 40) {
        if (typed) {
          await t.enterText(find.byType(TextField), 'x');
          await t.pump();
          await t.tap(find.text('Verificar'));
          await t.pump(const Duration(milliseconds: 300));
          await t.tap(find.text('Continuar'));
        } else {
          await t.tap(find.text('Sei  ✓'));
        }
        await _wait(t, 400);
        await t.pump(const Duration(milliseconds: 500)); // the result screen slides in
        expect(t.takeException(), isNull);
        if (typed && turns == 3) break;
      }
      if (!typed) expect(find.byType(CompleteScreen), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
      app.dispose();
    }
  });

  testWidgets('shop, quests, chest, streak repair, settings and the sound quiz', (t) async {
    await _start(t);
    app.addGems(5000);
    expect(app.buyFreeze(), isNull);
    expect(app.buyBoost(), isNull);
    expect(app.boostActive, isTrue);
    await _show(t, const ShopScreen());
    expect(t.takeException(), isNull);

    final gems = app.gems;
    for (final q in app.quests) {
      app.qProg[q.type.name] = q.target;
      app.claimQuest(q);
    }
    expect(app.openChest(), greaterThanOrEqualTo(0));
    expect(app.gems, greaterThan(gems));

    await _show(t, const SettingsScreen());
    for (final name in ['Sound effects', 'Haptics', 'Speaking exercises', 'Listening exercises', 'Weekly leagues']) {
      final before = [app.soundEnabled, app.hapticsEnabled, app.speakingEnabled, app.listeningEnabled, app.leaguesOn];
      await t.scrollUntilVisible(find.text(name), 200, scrollable: find.byType(Scrollable).first);
      await t.tap(find.text(name));
      await _wait(t);
      expect([app.soundEnabled, app.hapticsEnabled, app.speakingEnabled, app.listeningEnabled, app.leaguesOn], isNot(before), reason: name);
    }
    Sfx.enabled = false;

    await _show(t, const SoundDrill());
    for (var i = 0; i < 40 && find.text('DONE').evaluate().isEmpty; i++) {
      final opts = find.byWidgetPredicate((w) => w.runtimeType.toString() == 'Chunky' || w.runtimeType.toString() == '_Chunky');
      expect(opts, findsWidgets);
      await t.tap(opts.last);
      await _wait(t, 1500);
      expect(t.takeException(), isNull);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
    app.dispose();
  });
}
