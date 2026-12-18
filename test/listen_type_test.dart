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
  test('every mode yields the right types for every non-empty level', () {
    for (final s in cefrSections) {
      if (lessonsOfLevel(s.$1).isEmpty) continue;
      Set<ExType> types(LTMode m) {
        final l = generateListenTypeSession(m, s.$1, Random(1));
        expect(l, isNotEmpty, reason: '$m ${s.$1}');
        return l.map((e) => e.type).toSet();
      }
      expect(types(LTMode.dictation), {ExType.listenType});
      expect(types(LTMode.spelling), {ExType.listenType});
      expect(types(LTMode.comprehension).difference({ExType.tapHear, ExType.listenPick, ExType.bank}), isEmpty);
      expect(types(LTMode.writing), {ExType.type});
      expect(types(LTMode.mixed), contains(ExType.listenType));
      final vocab = {for (final l in lessonsOfLevel(s.$1)) for (final v in l.vocab) v.pt};
      for (final e in generateListenTypeSession(LTMode.spelling, s.$1, Random(2))) {
        expect(vocab, contains(e.answers.first));
        expect(e.speak, e.answers.first);
      }
    }
  });

  testWidgets('accent key inserts at the cursor', (t) async {
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
    String? got;
    final ex = generateListenTypeSession(LTMode.dictation, 'A1', Random(1)).first;
    await t.pumpWidget(MaterialApp(
      theme: buildTheme(false),
      home: Scaffold(body: ExerciseView(ex: ex, locked: false, verdict: null, onAnswer: (a) => got = a)),
    ));
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byType(TextField), 'ab');
    t.testTextInput.updateEditingValue(const TextEditingValue(text: 'ab', selection: TextSelection.collapsed(offset: 1)));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('accent-ã')));
    await t.pump();
    expect(got, 'aãb');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
    app.dispose();
  });
}
