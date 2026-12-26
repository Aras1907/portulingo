import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/logic/feedback.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/models.dart';
import 'package:portulingo/screens/lesson.dart';
import 'package:portulingo/screens/practice.dart';
import 'package:portulingo/sfx.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/state/srs.dart';
import 'package:portulingo/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _now = DateTime(2026, 3, 2, 12);

Future<void> _init([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  _now = DateTime(2026, 3, 2, 12);
  app = AppState(await SharedPreferences.getInstance(), clock: () => _now);
}

Exercise _typed(String pt, String en) => Exercise(type: ExType.type, prompt: 'Write this in Portuguese', key: pt, sentence: en, answers: [pt], display: pt);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hints name the mistake without giving the answer', () {
    String? h(String got, String want) => errorHint(got, [want]);
    expect(h('a casaco é preto', 'O casaco é preto.'), contains('gender'));
    expect(h('estou comendo pão', 'Estou a comer pão.'), contains('estar a'));
    expect(h('o mar é frio', 'O mar está frio.'), contains('Ser or estar'));
    expect(h('eu falas inglês', 'Eu falo inglês.'), contains('ending of “falas”'));
    expect(h('preto é o casaco', 'O casaco é preto.'), contains('order'));
    expect(h('gosto nadar', 'Gosto de nadar.'), 'One word is missing.');
    expect(h('gosto de muito nadar', 'Gosto de nadar.'), contains('too many'));
    for (final (got, want) in [('a casaco é preto', 'O casaco é preto.'), ('eu falas inglês', 'Eu falo inglês.')]) {
      final missing = want.toLowerCase().replaceAll('.', '').split(' ').where((w) => !got.contains(w));
      for (final m in missing.where((m) => m.length > 1)) {
        expect(h(got, want), isNot(contains(m)));
      }
    }
    expect(errorHint('the cat blue', ['The house is blue.'], portuguese: false), isNotNull);
    expect(errorHint('', ['x']), isNull);
  });

  test('a finished lesson schedules all of its words', () async {
    await _init();
    final l = allLessons.first;
    final bad = l.vocab.first.pt;
    app.finish(l.id, 9, 10, 60, missed: {bad});
    for (final v in l.vocab) {
      expect(app.srs[v.pt], isNotNull, reason: v.pt);
    }
    expect(app.srs[bad]!.intervalDays, 1);
    expect(app.dueCount, 0);
    _now = _now.add(const Duration(days: 3));
    expect(app.dueCount, l.vocab.map((v) => v.pt).toSet().length);
    app.reload(); // survives a restart
    expect(app.dueCount, greaterThan(0));
    app.dispose();
  });

  test('words from skipped units come in at most 10 a day', () async {
    await _init();
    app.placeAhead(5);
    expect(app.reviewWords().length, 10);
    for (final w in app.reviewWords()) {
      app.gradeWord(w, Grade.good);
    }
    expect(app.reviewWords(), isEmpty);
    expect(app.reviewWords(early: true).length, 10); // weakest first when reviewing early
    _now = _now.add(const Duration(days: 1));
    expect(app.reviewWords().length, 10);
    app.dispose();
  });

  test('review pays like a lesson, finishes the review quest and earns a day off each week', () async {
    await _init();
    expect(app.finish(null, 8, 10, 60, review: true).baseXp, 10);
    expect(app.finish(null, 8, 10, 60).baseXp, 5);
    for (var d = 2; d <= 7; d++) {
      _now = _now.add(const Duration(days: 1));
      expect(app.finish(null, 8, 10, 60, review: true).freezeEarned, d == 7, reason: 'day $d');
    }
    expect(app.freezes, 1);
    app.dispose();
  });

  test('every day has a remember-words quest; no speaking quest when speaking is off', () {
    for (var i = 0; i < 60; i++) {
      final d = DateTime(2026, 1, 1 + i);
      for (final speaking in [true, false]) {
        final q = questsForDate(d, speaking: speaking);
        expect(q.length, 3);
        expect({for (final x in q) x.type}.length, 3);
        expect(q.first.type, QType.recall);
        if (!speaking) expect(q.any((x) => x.type == QType.speak), false);
      }
    }
  });

  test('only changed values are written', () async {
    await _init();
    app.update(() => app.dailyGoal = 30);
    final p = await SharedPreferences.getInstance();
    await p.setInt('xp', 999); // written behind the app's back: must be left alone by an unrelated change
    app.xp = 999;
    app.update(() => app.soundEnabled = false);
    expect(p.getInt('xp'), 999);
    expect(p.getBool('soundEnabled'), false);
    expect(p.getInt('goal'), 30);
    app.dispose();
  });

  test('review: one exercise per word, harder as the memory gets stronger, listening can be off', () {
    final ls = allLessons.take(12).toList();
    final pool = {for (final l in ls) for (final v in l.vocab) v.pt: v}.values.toList();
    final sents = [for (final l in ls) ...l.sentences];
    for (var seed = 0; seed < 10; seed++) {
      for (final listening in [true, false]) {
        List<Exercise> gen(double s) => generateReview(pool.take(15).toList(), pool, sents, stability: (_) => s, listening: listening, rng: Random(seed));
        final weak = gen(.5), mid = gen(5), strong = gen(40);
        for (final l in [weak, mid, strong]) {
          expect(l.length, 15);
          expect({for (final e in l) e.word ?? e.key}, {for (final v in pool.take(15)) v.pt});
          if (!listening) expect(l.where((e) => e.type == ExType.listenPick || e.type == ExType.listenType), isEmpty);
        }
        expect(weak.every((e) => e.type == ExType.pick || e.type == ExType.listenPick), true);
        expect(strong.every((e) => e.type == ExType.type), true);
        for (final e in mid.where((e) => e.type == ExType.blank)) {
          expect(e.options.length, greaterThanOrEqualTo(2));
          expect(e.word!.toLowerCase(), contains(e.answers.first.toLowerCase())); // the gap is the word under review
        }
      }
    }
  });

  Future<void> open(WidgetTester t, List<Exercise> ex, {bool review = false}) async {
    t.view.physicalSize = const Size(1000, 2000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => null);
    Sfx.enabled = false;
    await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: LessonScreen(exercises: ex, lessonId: null, title: 'x', review: review)));
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<void> answer(WidgetTester t, String text) async {
    await t.enterText(find.byType(TextField), text);
    await t.pump();
    await t.tap(find.text('CHECK'));
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<void> cont(WidgetTester t) async {
    await t.tap(find.text('CONTINUE'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
  }

  testWidgets('a wrong answer gets a hint and one more try before the answer is shown', (t) async {
    await _init();
    final l = allLessons.first;
    app.completed.add(l.id);
    final w = l.vocab.first.pt;
    await open(t, [_typed(w, 'one'), _typed('Eu falo inglês.', 'I speak English.')], review: true);

    await answer(t, w); // right first time
    expect(app.srs[w]!.stability, closeTo(2.3065, .001));
    await cont(t);

    await answer(t, 'eu falas inglês');
    expect(find.text('Quase! Try once more'), findsOneWidget);
    expect(find.textContaining('Eu falo'), findsNothing);
    await t.pump(const Duration(milliseconds: 400)); // the hint has slid in
    await t.tap(find.text('CHECK')); // the same answer again does nothing
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('CONTINUE'), findsNothing);
    await answer(t, 'eu falo inglês');
    expect(find.text('Quase! Try once more'), findsNothing);
    await cont(t);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Revisão completa!'), findsOneWidget);
    expect(find.text('1 word remembered'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    app.dispose();
  });

  testWidgets('a missed item returns after three others and once more at the end', (t) async {
    await _init();
    final ex = [for (final w in ['gato', 'mesa', 'livro', 'porta', 'chave', 'janela', 'escola', 'praia']) _typed(w, 'en $w')];
    await open(t, ex);
    await answer(t, 'zzz');
    await t.enterText(find.byType(TextField), ''); // giving up works with an empty field too
    await t.pump();
    await t.tap(find.text('SHOW ANSWER'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('gato'), findsOneWidget);
    await cont(t);
    final seen = <String>[];
    for (var i = 0; i < 20 && find.byType(TextField).evaluate().isNotEmpty; i++) {
      final w = ex.map((e) => e.key).firstWhere((w) => find.text('en $w').evaluate().isNotEmpty);
      seen.add(w);
      await answer(t, w);
      await cont(t);
    }
    expect(seen, ['mesa', 'livro', 'porta', 'gato', 'chave', 'janela', 'escola', 'praia', 'gato']);
    await t.pump(const Duration(seconds: 5));
    app.dispose();
  });

  testWidgets('only the forgotten word of a sentence is marked as forgotten', (t) async {
    await _init({'fsrs': srsEncode({'a casa': SrsCard(5, 5, DateTime(2026, 2, 20)), 'pequeno': SrsCard(5, 5, DateTime(2026, 2, 20)), 'grande': SrsCard(5, 5, DateTime(2026, 2, 20))})});
    await open(t, [_typed('A casa é grande.', 'The house is big.')]);
    await answer(t, 'a casa é azul');
    await t.tap(find.text('SHOW ANSWER'));
    await t.pump(const Duration(milliseconds: 400));
    expect(app.srs['grande']!.stability, lessThan(5));
    expect(app.srs['a casa']!.stability, 5);
    expect(app.srs['pequeno']!.stability, 5);
    await t.pump(const Duration(seconds: 5));
    app.dispose();
  });

  testWidgets('practice page shows memory, characters come to rest', (t) async {
    await _init();
    app.placeAhead(2);
    app.gradeWord(app.deck.keys.first, Grade.good);
    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: const Scaffold(body: PracticePage())));
    expect(find.text('Your memory'), findsOneWidget);
    expect(find.textContaining('about 100%'), findsOneWidget);
    await t.pumpAndSettle(); // would time out if anything kept animating
    app.dispose();
  });
}
