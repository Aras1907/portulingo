import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/course.dart';
import 'state/app_state.dart';

/// Store-screenshot builds only (--dart-define=DEMO=true): a learner a few weeks in.
const demoMode = bool.fromEnvironment('DEMO');

Future<void> seedDemo(SharedPreferences p) async {
  if (p.getBool('demoSeeded') ?? false) return;
  final now = DateTime.now();
  String day(int ago) => dayKey(DateTime(now.year, now.month, now.day - ago));
  final done = [for (final u in units.take(3)) for (final l in u.lessons) l.id, ...units[3].lessons.take(2).map((l) => l.id)];
  final daily = {for (var i = 0; i < 23; i++) day(i): [40, 25, 60, 30, 55, 20, 45][i % 7]};
  await p.setStringList('done', done);
  await p.setString('lessonLevel', jsonEncode({for (final (i, id) in done.indexed) id: i < 8 ? 3 : (i < 14 ? 2 : 1)}));
  await p.setString('daily', jsonEncode(daily));
  await p.setInt('xp', 2340);
  await p.setInt('streak', 23);
  await p.setString('last', day(0));
  await p.setInt('goal', 20);
  await p.setInt('gems', 845);
  await p.setInt('freezes', 1);
  await p.setString('name', 'Sofia');
  await p.setString('joined', day(41));
  await p.setInt('leagueTier', 2);
  await p.setBool('onboarded', true);
  await p.setBool('demoSeeded', true);
}
