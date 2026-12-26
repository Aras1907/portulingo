import 'dart:math';
import '../widgets/icons.dart';

/// Flip to true once the stories feature calls `app.onStoryCompleted()`.
const storiesAvailable = true;

enum QType { xp, lessons, perfect, combo, mistakes, story, recall, speak }

class Quest {
  final QType type;
  final int target, gems;
  const Quest(this.type, this.target, this.gems);

  String get title => switch (type) {
        QType.xp => 'Earn $target XP',
        QType.lessons => 'Finish $target lesson${target > 1 ? 's' : ''}',
        QType.perfect => 'Get $target perfect lesson${target > 1 ? 's' : ''}',
        QType.combo => 'Get $target correct in a row',
        QType.mistakes => 'Finish a review',
        QType.story => 'Complete a story',
        QType.recall => 'Remember $target words',
        QType.speak => 'Say $target sentences out loud',
      };
  Ic get icon => switch (type) {
        QType.xp => Ic.bolt,
        QType.lessons => Ic.book,
        QType.perfect => Ic.target,
        QType.combo => Ic.flame,
        QType.mistakes => Ic.review,
        QType.story => Ic.story,
        QType.recall => Ic.brain,
        QType.speak => Ic.mic,
      };
}

/// Same date always yields the same 3 quests. Remembering words is always one of them, since spaced recall is
/// what makes words stick; the other two vary. Flawless lessons are not a quest: mistakes are part of learning.
List<Quest> questsForDate(DateTime d, {bool speaking = true}) {
  final r = Random(d.year * 10000 + d.month * 100 + d.day);
  int pick(List<int> xs) => xs[r.nextInt(xs.length)];
  final pool = [
    Quest(QType.xp, pick([20, 30, 50]), 10),
    Quest(QType.lessons, pick([1, 2, 3]), 10),
    Quest(QType.combo, pick([5, 8, 10]), 10),
    const Quest(QType.mistakes, 1, 10),
    if (storiesAvailable) const Quest(QType.story, 1, 15),
    Quest(QType.speak, pick([2, 3, 4]), 15),
  ]..shuffle(r);
  return [Quest(QType.recall, pick([10, 15, 20]), 15), ...pool.where((q) => speaking || q.type != QType.speak).take(2)];
}

int chestGems(DateTime d) => 25 + Random(d.year * 10000 + d.month * 100 + d.day + 7).nextInt(26);
const monthlyTarget = 30, monthlyGems = 100;
