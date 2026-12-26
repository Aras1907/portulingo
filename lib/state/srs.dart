import 'dart:convert';
import 'dart:math';

/// Spaced repetition with FSRS-6 (open algorithm, default weights from py-fsrs).
/// One card per word (key = vocab `pt`). Each card keeps how long the memory lasts (stability, in days),
/// how hard the word is (difficulty 1..10) and when it was last seen; the due day follows from those.
const srsKey = 'fsrs';

/// Older versions stored `[box, due]` here. It is only read, never written, so a phone still on the
/// old version keeps working with a synced account.
const srsOldKey = 'srs';
const _oldIntervalDays = [0, 1, 2, 4, 8, 16, 32];

/// Words come back when the chance of still knowing them has dropped to about this.
const targetRecall = .9;
const maxIntervalDays = 365;
const newWordsPerDay = 10;

enum Grade { again, hard, good, easy }

/// How well a word is known, from its stability.
enum Strength { fresh, growing, familiar, strong }

const _w = [
  0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, 0.1666, 0.796, //
  1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542,
];
final double _decay = -_w[20];
final double _factor = pow(.9, 1 / _decay) - 1;

int _dayNo(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

class SrsCard {
  final double stability, difficulty;
  final DateTime last;
  const SrsCard(this.stability, this.difficulty, this.last);

  int get intervalDays => (stability / _factor * (pow(targetRecall, 1 / _decay) - 1)).round().clamp(1, maxIntervalDays);

  /// Whole calendar days, so a word learned in the evening is ready the next morning.
  int daysSince(DateTime now) => max(0, _dayNo(now) - _dayNo(last));
  int overdue(DateTime now) => daysSince(now) - intervalDays;
  bool isDue(DateTime now) => overdue(now) >= 0;

  /// Estimated chance of remembering the word at [now].
  double recall(DateTime now) => pow(1 + _factor * daysSince(now) / stability, _decay).toDouble();

  Strength get strength => stability < 7 ? Strength.growing : stability < 30 ? Strength.familiar : Strength.strong;
}

double _d0(Grade g) => _w[4] - exp(_w[5] * g.index) + 1;

/// The card after an answer. A missing card counts as new.
SrsCard srsGrade(SrsCard? c, Grade g, DateTime now) {
  if (c == null) return SrsCard(_w[g.index], _d0(g).clamp(1.0, 10.0), now);
  final s = c.stability, d = c.difficulty, days = c.daysSince(now);
  final double next;
  if (days == 0) {
    var k = exp(_w[17] * (g.index - 2 + _w[18])) * pow(s, -_w[19]);
    if (g != Grade.again) k = max(k, 1.0);
    next = s * k;
  } else if (g == Grade.again) {
    final forget = _w[11] * pow(d, -_w[12]) * (pow(s + 1, _w[13]) - 1) * exp((1 - c.recall(now)) * _w[14]);
    next = min(forget, s / exp(_w[17] * _w[18]));
  } else {
    final bonus = g == Grade.hard ? _w[15] : g == Grade.easy ? _w[16] : 1.0;
    next = s * (1 + exp(_w[8]) * (11 - d) * pow(s, -_w[9]) * (exp((1 - c.recall(now)) * _w[10]) - 1) * bonus);
  }
  final moved = d + (10 - d) * (-_w[6] * (g.index - 2)) / 9;
  final diff = _w[7] * _d0(Grade.easy) + (1 - _w[7]) * moved;
  return SrsCard(next.clamp(.001, 36500.0), diff.clamp(1.0, 10.0), now);
}

/// Stored as `[stability, difficulty, last seen in minutes since epoch]`.
String srsEncode(Map<String, SrsCard> m) => jsonEncode({
  for (final e in m.entries)
    e.key: [
      double.parse(e.value.stability.toStringAsFixed(3)),
      double.parse(e.value.difficulty.toStringAsFixed(2)),
      e.value.last.millisecondsSinceEpoch ~/ 60000,
    ],
});

Map<String, dynamic> _json(String? s) {
  try {
    final m = jsonDecode(s ?? '{}');
    return m is Map<String, dynamic> ? m : {};
  } catch (_) {
    return {};
  }
}

/// Reads the cards, taking words that only exist in the [old] box format along.
Map<String, SrsCard> srsDecode(String? s, [String? old]) {
  final out = <String, SrsCard>{};
  _json(old).forEach((k, v) {
    if (v is! List || v.length != 2 || v[0] is! int || v[1] is! int) return;
    final days = max(1, _oldIntervalDays[(v[0] as int).clamp(0, 6)]);
    // Same interval as before, so nothing becomes due earlier or later than it was.
    out[k] = SrsCard(v[0] == 0 ? _w[0] : days.toDouble(), 5, DateTime.fromMillisecondsSinceEpoch(v[1] as int).subtract(Duration(days: days)));
  });
  _json(s).forEach((k, v) {
    if (v is! List || v.length != 3 || v.any((x) => x is! num)) return;
    out[k] = SrsCard((v[0] as num).toDouble().clamp(.001, 36500.0), (v[1] as num).toDouble().clamp(1.0, 10.0), DateTime.fromMillisecondsSinceEpoch((v[2] as num).toInt() * 60000));
  });
  return out;
}

int srsDueCount(Iterable<String> deck, Map<String, SrsCard> s, DateTime now) => deck.where((k) => s[k]?.isDue(now) ?? false).length;

/// Due cards first (the ones most likely to be slipping away first), then new ones (at most [maxNew]).
List<String> srsPick(Iterable<String> deck, Map<String, SrsCard> s, DateTime now, {int size = 15, int maxNew = newWordsPerDay}) {
  final recall = {for (final k in deck) if (s[k]?.isDue(now) ?? false) k: s[k]!.recall(now)};
  final due = recall.keys.toList()..sort((a, b) => recall[a]!.compareTo(recall[b]!));
  return [...due, ...deck.where((k) => s[k] == null).take(maxNew)].take(size).toList();
}

/// Session queue: a miss comes back a few cards later until it is answered right.
class SrsQueue {
  final List<String> _q;
  final Set<String> _answered = {};
  final int total;
  SrsQueue(List<String> keys, {this.gap = 3}) : _q = [...keys], total = keys.length;
  final int gap;
  String? get current => _q.isEmpty ? null : _q.first;
  String? get second => _q.length > 1 ? _q[1] : null;
  bool get done => _q.isEmpty;
  int get left => _q.length;

  /// Returns true when this was the card's first answer (only that one is graded).
  bool answer(bool right) {
    if (_q.isEmpty) return false;
    final k = _q.removeAt(0);
    final first = _answered.add(k);
    if (!right) _q.insert(gap < _q.length ? gap : _q.length, k);
    return first;
  }
}
