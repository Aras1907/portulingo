import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> make(DateTime Function() clock, [Map<String, Object> init = const {}]) async {
  SharedPreferences.setMockInitialValues(init);
  return AppState(await SharedPreferences.getInstance(), clock: clock);
}

void main() {
  test('streak freeze is consumed for each missed day, else streak is lost', () async {
    var t = DateTime(2026, 3, 10, 12);
    final a = await make(() => t);
    a.finish('u1l1', 5, 5, 30);
    expect(a.streak, 1);
    a.freezes = 2;
    t = DateTime(2026, 3, 12, 12); // missed 11th
    expect(a.streak, 1);
    expect(a.freezes, 1);
    expect(a.frozen, contains('2026-03-11'));
    t = DateTime(2026, 3, 15, 12); // missed 13th and 14th, only 1 freeze
    expect(a.streak, 0);
    expect(a.lostStreak, 1);
    a.dispose();
  });

  test('quests are deterministic per date and differ across dates', () {
    final d = DateTime(2026, 5, 4);
    final x = questsForDate(d), y = questsForDate(DateTime(2026, 5, 4, 20));
    expect([for (final q in x) '${q.type}${q.target}'], [for (final q in y) '${q.type}${q.target}']);
    expect(x.length, 3);
    expect({for (final q in x) q.type}.length, 3);
    final other = [for (var i = 1; i < 10; i++) questsForDate(DateTime(2026, 5, 4 + i)).map((q) => '${q.type}${q.target}').join()];
    expect(other.toSet().length, greaterThan(1));
  });

  test('gems can never go negative', () async {
    final a = await make(DateTime.now);
    a.addGems(50);
    expect(a.spendGems(60), false);
    expect(a.gems, 50);
    expect(a.buyFreeze(), 'Not enough gems');
    expect(a.gems, 50);
    a.dispose();
  });
}
