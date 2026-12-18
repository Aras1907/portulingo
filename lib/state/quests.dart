import 'dart:math';

/// Flip to true once the stories feature calls `app.onStoryCompleted()`.
const storiesAvailable = true;

enum QType { xp, lessons, perfect, combo, mistakes, story }

class Quest {
  final QType type;
  final int target, gems;
  const Quest(this.type, this.target, this.gems);

  String get title => switch (type) {
        QType.xp => 'Earn $target XP',
        QType.lessons => 'Finish $target lesson${target > 1 ? 's' : ''}',
        QType.perfect => 'Get $target perfect lesson${target > 1 ? 's' : ''}',
        QType.combo => 'Get $target correct in a row',
        QType.mistakes => 'Practice your mistakes',
        QType.story => 'Complete a story',
      };
  String get emoji => switch (type) {
        QType.xp => '⚡',
        QType.lessons => '📘',
        QType.perfect => '🎯',
        QType.combo => '🔥',
        QType.mistakes => '🩹',
        QType.story => '📖',
      };
}

/// Same date always yields the same 3 quests.
List<Quest> questsForDate(DateTime d) {
  final r = Random(d.year * 10000 + d.month * 100 + d.day);
  final pool = [for (final t in QType.values) if (t != QType.story || storiesAvailable) t]..shuffle(r);
  int pick(List<int> xs) => xs[r.nextInt(xs.length)];
  return [
    for (final t in pool.take(3))
      switch (t) {
        QType.xp => Quest(t, pick([20, 30, 50]), 10),
        QType.lessons => Quest(t, pick([1, 2, 3]), 10),
        QType.perfect => Quest(t, pick([1, 2]), 15),
        QType.combo => Quest(t, pick([5, 8, 10]), 10),
        QType.mistakes => Quest(t, 1, 10),
        QType.story => Quest(t, 1, 15),
      }
  ];
}

int chestGems(DateTime d) => 25 + Random(d.year * 10000 + d.month * 100 + d.day + 7).nextInt(26);
const monthlyTarget = 30, monthlyGems = 100;
