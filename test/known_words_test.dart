import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/logic/checker.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/models.dart';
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

  test('a known word is never asked again, in any kind of session', () async {
    await _init();
    final known = units.first.lessons.first.vocab.take(3).map((v) => v.pt).toSet();
    app.completed.addAll(units.take(3).expand((u) => u.lessons).map((l) => l.id));
    app.mistakes = [...known];
    app.markKnown(known);
    final knownMeanings = {for (final v in units.first.lessons.first.vocab) if (known.contains(v.pt)) v.en.first};
    expect(app.mistakes, isEmpty);
    for (var seed = 0; seed < 12; seed++) {
      final r = Random(seed);
      final all = [
        for (final l in units.take(3).expand((u) => u.lessons)) ...generateLesson(l, r),
        ...generateUnitReview(0, r),
        ...generateUnitReview(1, r, true),
        ...generateJumpTest(2, r),
        ...generatePractice(known.toList(), [for (final l in units.first.lessons) ...l.vocab], [for (final l in units.first.lessons) ...l.sentences], r),
        ...generateListeningPractice(r),
        for (final m in LTMode.values) ...generateListenTypeSession(m, 'A1', r),
      ];
      for (final e in all) {
        final why = '${e.type} ${e.key} ${e.display}';
        expect(known.contains(e.key), isFalse, reason: why);
        // not even inside a sentence or a chat line
        final shown = ' ${normalize([e.sentence, e.display, ...e.answers].nonNulls.join(' | '))} ';
        for (final w in known) {
          if (e.prompt != typeEnPrompt && e.type != ExType.bank) expect(shown.contains(' ${normalize(coreWord(w))} '), isFalse, reason: '$why shows $w');
        }
        expect(known.contains(e.word), isFalse, reason: why);
        expect(e.pairs.any((p) => known.contains(p.$1)), isFalse, reason: why);
        // nor offered as a wrong choice
        // nor as a spare word tile (one that is not part of the answer)
        if (e.type == ExType.bank || e.type == ExType.tapHear || e.type == ExType.blank) {
          final needed = tokens(e.answers.join(' ')).map(normalize).toSet();
          final spare = e.options.map(normalize).where((o) => !needed.contains(o));
          expect(spare.where(known.contains), isEmpty, reason: why);
        }
        // and there is always a real choice to make
        if (e.type == ExType.pick || e.type == ExType.listenPick) expect(e.options.length, greaterThanOrEqualTo(3), reason: why);
        if (e.type == ExType.listenPick) expect(e.options.any(known.contains), isFalse, reason: why);
        if (e.emojiOptions) expect(e.labels.any(knownMeanings.contains), isFalse, reason: why);
      }
      expect(app.reviewWords(early: true).where(known.contains), isEmpty);
    }
  });

  test('after one lesson with most words known, every question still has choices', () async {
    await _init();
    final l = units.first.lessons.first;
    app.completed.add(l.id);
    app.markKnown(l.vocab.take(3).map((v) => v.pt));
    for (var seed = 0; seed < 20; seed++) {
      final r = Random(seed);
      final words = [for (final k in app.reviewWords(early: true)) app.deck[k]!];
      for (final e in [
        ...generatePractice(const [], l.vocab, l.sentences, r),
        ...generateReview(words, app.deck.values.toList(), l.sentences, stability: (_) => 0, rng: r),
      ]) {
        if (e.type == ExType.pick || e.type == ExType.listenPick) expect(e.options.length, greaterThanOrEqualTo(3), reason: '${e.type} ${e.key}');
      }
    }
  });

  test('a lesson or unit of known words is completed, and old marks count too', () async {
    await _init();
    final first = units.first.lessons.first;
    app.markKnown(first.vocab.map((v) => v.pt));
    expect(app.isDone(first.id), isTrue);
    expect(app.currentId, units.first.lessons[1].id);
    expect(generateLesson(first, Random(1)), isEmpty);
    app.markKnown([for (final l in units.first.lessons) for (final v in l.vocab) v.pt]);
    expect(app.unitDone(0), isTrue);
    expect(app.checkpointsDone, contains(0));
    expect(app.currentId, units[1].lessons.first.id);
    expect(generateUnitReview(0, Random(1)), isEmpty);
    // marked with an older version of the app: completed when the app loads
    final p = await SharedPreferences.getInstance();
    await p.setStringList('done', []);
    app.reload();
    expect(app.unitDone(0), isTrue);
  });

  testWidgets('a session with nothing left to learn says so', (t) async {
    await _init();
    await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: const LessonScreen(exercises: [], lessonId: null, title: 'x')));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Já sabes tudo!'), findsOneWidget);
    expect(t.takeException(), isNull);
    app.dispose();
  });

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
        expect(exs, isEmpty, reason: lesson.id);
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

