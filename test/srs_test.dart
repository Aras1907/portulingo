import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/state/srs.dart';

void main() {
  final now = DateTime(2026, 1, 10, 20);
  SrsCard card(double s, int daysAgo) => SrsCard(s, 5, now.subtract(Duration(days: daysAgo)));

  test('matches the reference FSRS-6 implementation (py-fsrs 6.3.4)', () {
    // (grade, days since the last answer, stability, difficulty, next interval)
    const runs = [
      [(2, 0, 2.3065, 2.1181, 2), (2, 2, 10.9643, 2.1112, 11), (2, 11, 46.2802, 2.1043, 46), (2, 46, 162.8622, 2.0975, 163)],
      [(2, 0, 2.3065, 2.1181, 2), (0, 3, 0.6369, 7.3945, 1), (2, 1, 2.4466, 7.3823, 2), (1, 4, 5.8862, 8.2475, 6), (3, 9, 22.1192, 7.6471, 22), (2, 40, 57.4759, 7.6347, 57)],
      [(0, 0, 0.212, 6.4133, 1), (2, 0, 0.2467, 6.4021, 1), (2, 1, 2.0215, 6.3909, 2), (0, 0, 0.6852, 8.799, 1), (1, 2, 1.6996, 9.1879, 2)],
      [(1, 0, 1.2931, 5.1122, 1), (2, 30, 18.3743, 5.1023, 18), (0, 60, 2.1967, 8.3754, 2), (2, 2, 4.7427, 8.3622, 5)],
    ];
    for (final run in runs) {
      SrsCard? c;
      var t = now;
      for (final (g, days, s, d, next) in run) {
        t = DateTime(t.year, t.month, t.day + days, 20);
        c = srsGrade(c, Grade.values[g], t);
        expect(c.stability, closeTo(s, .0002), reason: '$run');
        expect(c.difficulty, closeTo(d, .0002), reason: '$run');
        expect(c.intervalDays, next, reason: '$run');
      }
    }
  });

  test('a word learned in the evening is due by calendar day', () {
    final c = srsGrade(null, Grade.again, now); // 1 day
    expect(c.isDue(DateTime(2026, 1, 10, 23, 59)), false);
    expect(c.isDue(DateTime(2026, 1, 11, 7)), true);
  });

  test('pick: most at risk first, new capped, size capped', () {
    final deck = [for (var i = 0; i < 30; i++) 'w$i'];
    final s = {'w5': card(4, 5), 'w6': card(4, 9), 'w7': card(8, 1)};
    final p = srsPick(deck, s, now);
    expect(p.take(2), ['w6', 'w5']);
    expect(p.contains('w7'), false);
    expect(p.length, 12); // 2 due + 10 new
    expect(srsPick(deck, s, now, size: 5).length, 5);
    expect(srsDueCount(deck, s, now), 2);
    expect(srsPick([], {}, now), isEmpty);
  });

  test('queue re-queues misses and grades first answer only', () {
    final q = SrsQueue(['a', 'b', 'c', 'd', 'e']);
    expect(q.answer(false), true); // a missed
    expect(q.current, 'b');
    q.answer(true);
    q.answer(true);
    q.answer(true); // a comes back after 3 more
    expect(q.current, 'a');
    expect(q.second, 'e');
    expect(q.answer(true), false); // not the first answer
    q.answer(true); // e
    expect(q.done, true);
    expect(q.answer(true), false); // empty is safe
  });

  test('encode/decode roundtrip and garbage', () {
    final c = srsDecode(srsEncode({'olá': card(12.5, 3)}))['olá']!;
    expect((c.stability, c.difficulty, c.daysSince(now)), (12.5, 5.0, 3));
    expect(srsDecode('nope', 'nope'), isEmpty);
    expect(srsDecode('{"a":[1],"b":["x",1,2]}', '{"a":[1]}'), isEmpty);
  });

  test('cards from the old boxes keep their due day, and new cards win over old ones', () {
    const days = [0, 1, 2, 4, 8, 16, 32];
    for (var box = 0; box < 7; box++) {
      for (final shift in [-3, 0, 5]) {
        final due = DateTime(2026, 1, 10 + shift, 9);
        final c = srsDecode(null, jsonEncode({'x': [box, due.millisecondsSinceEpoch]}))['x']!;
        final dueDay = c.last.add(Duration(days: c.intervalDays));
        expect((dueDay.month, dueDay.day), (due.month, due.day), reason: 'box $box');
        if (box > 0) expect(c.intervalDays, days[box]);
      }
    }
    expect(srsDecode(srsEncode({'x': card(20, 0)}), '{"x":[1,0]}')['x']!.stability, 20);
  });
}
