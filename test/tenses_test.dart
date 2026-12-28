import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/data/dictionary.dart';
import 'package:portulingo/data/stories.dart';
import 'package:portulingo/data/verb_forms.dart';
import 'package:portulingo/data/verbs.dart';
import 'package:portulingo/logic/checker.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/logic/verb_drill.dart';
import 'package:portulingo/screens/lesson.dart';
import 'package:portulingo/screens/tenses.dart';
import 'package:portulingo/sfx.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:portulingo/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> start([Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues({'onboarded': true, ...saved});
    final p = await SharedPreferences.getInstance();
    app = AppState(p);
    return p;
  }

  Set<String> words(int unit) => {for (final l in units[unitPlace(unit)].lessons) for (final v in l.vocab) v.pt};

  test('verb tables are complete and European', () {
    for (final v in verbs) {
      for (final t in Tense.values) {
        final f = v.forms(t);
        expect(f.length, t == Tense.command ? anyOf(0, 2) : 5, reason: '${v.pt} ${t.name}');
        expect(f.every((x) => x.isNotEmpty && x != '?'), isTrue, reason: '${v.pt} ${t.name}');
      }
      // in Portugal the past "we" of -ar verbs has an accent
      if (v.pt.endsWith('ar') && !const ['dar', 'estar'].contains(v.pt)) expect(v.forms(Tense.past)[3], endsWith('ámos'));
    }
    expect(verbForms['fazer']!.split('|')[1], 'fiz fizeste fez fizemos fizeram');
  });

  test('every drill question has one right answer among real choices', () {
    for (final v in verbs) {
      for (final t in Tense.values) {
        for (final e in verbDrill(tenses: [t], verb: v, rng: Random(1))) {
          expect(e.options.toSet().length, e.options.length, reason: e.key);
          expect(e.options.length, 4, reason: '${e.key} ${e.options}');
          expect(e.options.where((o) => checkAnswer(o, e.answers, typos: false) != Verdict.wrong).length, 1, reason: '${e.key} ${e.options}');
          expect(e.display.contains(e.answers.first), isTrue);
          for (final w in tokens(e.display)) {
            expect(hintFor(w), isNotNull, reason: w);
          }
        }
      }
    }
    expect(verbDrill(rng: Random(2)).length, 12);
    for (final t in Tense.values) {
      expect(verbDrill(tenses: [t], rng: Random(3)).length, 12, reason: t.name);
    }
  });

  test('a unit holds the words its title promises', () {
    expect(words(7), containsAll(['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo']));
    expect(words(51), containsAll(['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro']));
    expect(words(21), containsAll(['era', 'tinha', 'estava', 'havia', 'costumava']));
    expect(words(23), containsAll(['espera', 'fala', 'abre', 'siga']));
    expect(cefrOf(unitPlace(45)), 'A1');
    expect(cefrOf(unitPlace(48)), 'A2');
    expect(cefrOf(unitPlace(50)), 'B1');
    expect({for (final u in units) u.number}.length, units.length);
  });

  test('progress saved before the new units stays with the right unit', () async {
    // unit 17 finished and legendary, unit 4 reviewed: saved by an older version as 16 and 3
    final p = await start({'done': [for (final u in units.where((u) => u.number <= 17)) for (final l in u.lessons) l.id], 'cpDone': ['3', '16'], 'legendary': ['16']});
    expect({for (final u in app.checkpointsDone) units[u].number}, {4, 17});
    expect({for (final u in app.legendaryUnits) units[u].number}, {17});
    app.markCheckpoint(unitPlace(46));
    expect(p.getStringList('cpDone'), unorderedEquals(['3', '16', '45']));
    // the new unit comes up next, and what was finished after it stays open
    expect(app.currentId, 'u45l1');
    expect(app.isUnlocked('u3l1'), isTrue);
    expect(app.isUnlocked('u18l1'), isFalse, reason: 'the new unit 48 comes first');
    expect(units[stories.firstWhere((s) => s.id == 'st18').unlockAfterUnit].number, 17);
    app.dispose();
  });

  testWidgets('tense screens and a drill', (t) async {
    await start();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => null);
    Sfx.enabled = false;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(500, 2600);
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = .6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: const TensesScreen()));
    await t.tap(find.text('Pretérito perfeito'));
    await t.pumpAndSettle();
    expect(find.text('falei'), findsOneWidget);
    await t.tap(find.text('fazer'));
    await t.pump();
    expect(find.text('fizemos'), findsOneWidget);
    await t.tap(find.text('PRACTISE THIS TENSE'));
    await t.pumpAndSettle();
    expect(find.byType(LessonScreen), findsOneWidget);
    // a wrong answer is not kept as a mistake to review: it is not a course word
    final ex = t.widget<LessonScreen>(find.byType(LessonScreen)).exercises.first;
    await t.tap(find.text(ex.options.firstWhere((o) => o != ex.answers.first)).last);
    await t.pump();
    await t.tap(find.text('CHECK'));
    await t.pump(const Duration(seconds: 1));
    expect(app.mistakes, isEmpty);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
    app.dispose();
  });
}
