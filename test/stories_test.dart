import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/data/sounds.dart';
import 'package:portulingo/data/stories.dart';
import 'package:portulingo/state/story_progress.dart';
import 'package:portulingo/screens/sounds.dart';
import 'package:portulingo/screens/stories.dart';
import 'package:portulingo/screens/story_player.dart';
import 'package:portulingo/screens/practice.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('first story is open, others need their unit completed', () {
    expect(storyUnlocked(stories.first, {}), true);
    final s = stories.firstWhere((s) => s.unlockAfterUnit == 0);
    expect(storyUnlocked(s, {}), false);
    final all = {for (final l in units[0].lessons) l.id};
    expect(storyUnlocked(s, {...all}..remove(all.first)), false);
    expect(storyUnlocked(s, all), true);
  });

  test('shuffle keeps the correct answer mapped', () {
    for (final q in [for (final s in stories) ...s.questions]) {
      for (var seed = 0; seed < 5; seed++) {
        final (opts, c) = shuffledOptions(q, Random(seed));
        expect(opts.length, q.options.length);
        expect(opts[c], q.options[q.correct]);
      }
    }
  });

  test('progress persists', () async {
    SharedPreferences.setMockInitialValues({});
    final p = StoryProgress();
    expect(await p.complete('st01'), true);
    expect(await p.complete('st01'), false);
    final q = StoryProgress();
    await q.load();
    expect(q.isDone('st01'), true);
    expect(q.isDone('st02'), false);
  });

  test('sound groups line up with the data', () {
    expect(soundTips[9].symbol, 'á â');
    expect(soundTips[10].symbol, 'ã');
    expect(soundTips.length, greaterThan(16));
  });
  testWidgets('stories, player, sounds and words screens render', (t) async {
    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
    for (final w in [const StoriesScreen(), const SoundsScreen(), const SoundDrill(), const WordsScreen(), StoryPlayer(story: stories.first)]) {
      await t.pumpWidget(MaterialApp(home: w));
      await t.pump(const Duration(milliseconds: 300));
      expect(tester(t), isNull);
    }
    await t.pumpWidget(const SizedBox());
    app.dispose();
  });
}

Object? tester(WidgetTester t) => t.takeException();
