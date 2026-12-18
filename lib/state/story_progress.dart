import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/course.dart';
import '../data/stories.dart';

const storyXp = 14;

/// Completed story ids, persisted in SharedPreferences.
class StoryProgress extends ChangeNotifier {
  static const _key = 'stories_done';
  final Set<String> done = {};

  Future<void> load() async {
    done
      ..clear()
      ..addAll((await SharedPreferences.getInstance()).getStringList(_key) ?? const []);
    notifyListeners();
  }

  bool isDone(String id) => done.contains(id);

  /// Returns true the first time a story is completed.
  Future<bool> complete(String id) async {
    final first = done.add(id);
    if (first) {
      notifyListeners();
      await (await SharedPreferences.getInstance()).setStringList(_key, done.toList());
    }
    return first;
  }
}

final storyProgress = StoryProgress();

bool unitComplete(int unit, Set<String> completed) =>
    unit >= 0 && unit < units.length && units[unit].lessons.every((l) => completed.contains(l.id));

/// A story is open when it has no prerequisite or its unit is fully completed.
bool storyUnlocked(Story s, Set<String> completed) => s.unlockAfterUnit < 0 || unitComplete(s.unlockAfterUnit, completed);

/// Data always has the correct option first; shuffle and return the new index of the correct one.
(List<String>, int) shuffledOptions(StoryQuestion q, [Random? rng]) {
  final order = List.generate(q.options.length, (i) => i)..shuffle(rng);
  return ([for (final i in order) q.options[i]], order.indexOf(q.correct));
}
