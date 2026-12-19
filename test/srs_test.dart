import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/state/srs.dart';

void main() {
  final now = DateTime(2026, 1, 10);
  final t = now.millisecondsSinceEpoch;
  const day = 86400000;

  test('grade moves boxes and sets due dates', () {
    final a = srsGrade(null, true, now);
    expect(a.box, 1);
    expect(a.due, t + day);
    final b = srsGrade(a, true, now);
    expect((b.box, b.due), (2, t + 2 * day));
    expect(srsGrade(const SrsCard(6, 0), true, now).box, 6);
    final w = srsGrade(b, false, now);
    expect((w.box, w.due), (0, t));
  });

  test('pick: due first, new capped, size capped', () {
    final deck = [for (var i = 0; i < 30; i++) 'w$i'];
    final s = {'w5': SrsCard(2, t - day), 'w6': SrsCard(1, t - 2 * day), 'w7': SrsCard(3, t + day)};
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
    final m = {'olá': const SrsCard(3, 123)};
    expect(srsDecode(srsEncode(m))['olá']!.box, 3);
    expect(srsDecode('nope'), isEmpty);
    expect(srsDecode('{"a":[1]}'), isEmpty);
  });
}
