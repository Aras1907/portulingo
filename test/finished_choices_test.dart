import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/data/stories.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/models.dart';
import 'package:portulingo/screens/home.dart';
import 'package:portulingo/screens/lesson.dart';
import 'package:portulingo/screens/listen_type.dart';
import 'package:portulingo/screens/practice.dart';
import 'package:portulingo/screens/stories.dart';
import 'package:portulingo/sfx.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/state/srs.dart';
import 'package:portulingo/state/story_progress.dart';
import 'package:portulingo/theme.dart';
import 'package:portulingo/widgets/chunky.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<String> _words(Iterable<Lesson> ls) => [for (final l in ls) for (final v in l.vocab) v.pt];

Future<void> _show(WidgetTester t, Widget home) async {
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => null);
  Sfx.enabled = false;
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(500, 2600);
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = .6;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: home));
  await t.pump(const Duration(seconds: 1));
}

Chunky _button(WidgetTester t, String text) => t.widget<Chunky>(find.ancestor(of: find.text(text), matching: find.byType(Chunky)).first);
bool _grey(WidgetTester t, String text) => _button(t, text).color == C.locked;
bool _open(WidgetTester t, String text) => _button(t, text).onTap != null;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'streak': 1, 'last': dayKey(DateTime.now())});
    app = AppState(await SharedPreferences.getInstance());
    storyProgress.done.clear();
  });

  const page = Scaffold(body: PracticePage());
  const drills = ['Daily review', 'Cartões', 'Speaking practice', 'Listening practice', 'Random review'];

  test('every lesson has words', () => expect(allLessons.where((l) => l.vocab.isEmpty), isEmpty));

  testWidgets('practice: a finished review turns grey and leaves the rest open', (t) async {
    app.placeAhead(2);
    await _show(t, page);
    for (final d in drills) {
      expect([_grey(t, d), _open(t, d)], [false, true], reason: d);
    }
    expect(_grey(t, 'Review mistakes'), isTrue);
    app.update(() {
      for (final k in app.deck.keys) {
        app.gradeWord(k, Grade.easy);
      }
    });
    await t.pump();
    for (final d in ['Daily review', 'Cartões']) {
      expect([_grey(t, d), _open(t, d)], [true, false], reason: d);
    }
    for (final d in ['Speaking practice', 'Listening practice', 'Random review', 'Histórias', 'Ouvir e Escrever', 'Sons', 'Words learned']) {
      expect([_grey(t, d), _open(t, d)], [false, true], reason: d);
    }
    app.dispose();
  });

  testWidgets('practice: with every word known, drills are grey and an open one never starts empty', (t) async {
    app.placeAhead(2);
    app.markKnown(_words(units.take(2).expand((u) => u.lessons)));
    await _show(t, page);
    for (final d in drills) {
      expect([_grey(t, d), _open(t, d)], [true, false], reason: d);
    }
    expect(find.text('Nothing left: you know all these words'), findsNWidgets(drills.length));
    // unmarking one brings them back
    app.unmarkKnown([units.first.lessons.first.vocab.first.pt]);
    await t.pump();
    expect(_open(t, 'Random review'), isTrue);
    app.dispose();
  });

  test('a mistake that can no longer be asked is not offered', () {
    app.placeAhead(1);
    final l = units.first.lessons.first;
    final s = units.first.lessons.expand((l) => l.sentences).first.pt.first;
    app.mistakes = [l.vocab.first.pt, s];
    expect(leftToLearn().mistakes(app.mistakes), app.mistakes);
    app.markKnown(_words(units.first.lessons));
    expect(leftToLearn().mistakes([l.vocab.first.pt, s]), isNot(contains(l.vocab.first.pt)));
    app.dispose();
  });

  testWidgets('listening: only the level with nothing left is grey', (t) async {
    final level = lessonsOfLevel('A1');
    app.markKnown(_words(level));
    for (final m in LTMode.values) {
      for (final s in cefrSections) {
        if (listenTypeModesLeft(s.$1).contains(m)) expect(generateListenTypeSession(m, s.$1), isNotEmpty, reason: '${s.$1} $m');
      }
    }
    await _show(t, const ListenTypeScreen());
    ChoiceChip chip(String l) => t.widget<ChoiceChip>(find.ancestor(of: find.text(l), matching: find.byType(ChoiceChip)));
    expect(chip('A1').onSelected, isNull);
    expect(chip('A2').selected, isTrue);
    expect([_grey(t, 'Ditado'), _open(t, 'Ditado')], [false, true]);
    app.dispose();
  });

  testWidgets('path: a known unit is grey, the next one can be started', (t) async {
    app.markKnown(_words(units.first.lessons));
    await _show(t, const Scaffold(body: LearnPage()));
    expect(_grey(t, units[0].title), isTrue);
    expect(_grey(t, units[1].title), isFalse);
    final nodes = find.byWidgetPredicate((w) => w is Chunky && w.circle);
    final n = units.first.lessons.length;
    for (var i = 0; i < n + 2; i++) {
      expect(t.widget<Chunky>(nodes.at(i)).color, C.locked, reason: 'node $i'); // lessons, review, legendary
    }
    await t.tap(nodes.first);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Nothing left to learn'), findsOneWidget);
    expect(find.text('LEVEL UP'), findsNothing);
    // the current lesson, in the next unit
    await t.tap(nodes.at(n + 2));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('START +10 XP'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
    app.dispose();
  });

  testWidgets('path: only the lesson at the top level is grey, and it can be practised again', (t) async {
    final l = units.first.lessons;
    app.completed.addAll([l[0].id, l[1].id]);
    app.lessonLevel[l[0].id] = 5;
    await _show(t, const Scaffold(body: LearnPage()));
    final nodes = find.byWidgetPredicate((w) => w is Chunky && w.circle);
    expect([for (var i = 0; i < 3; i++) t.widget<Chunky>(nodes.at(i)).color], [C.locked, C.yellow, units.first.color]);
    await t.tap(nodes.first);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('PRACTISE AGAIN'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('stories: a story already read is grey and still opens', (t) async {
    app.placeAhead(units.length);
    storyProgress.done.add(stories.first.id);
    await _show(t, const StoriesScreen());
    expect([_grey(t, stories[0].title), _open(t, stories[0].title)], [true, true]);
    expect(_grey(t, stories[1].title), isFalse);
    await t.pumpWidget(const SizedBox());
    app.dispose();
  });
}
