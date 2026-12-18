import 'package:sqlite3/sqlite3.dart';

const promoteTop = 7, demoteBottom = 5, maxTier = 9;

DateTime weekStartOf(DateTime t) {
  final u = t.toUtc();
  return DateTime.utc(u.year, u.month, u.day).subtract(Duration(days: u.weekday - 1));
}

String iso(DateTime t) {
  final s = t.toUtc().toIso8601String();
  return s.replaceFirst(RegExp(r'\.\d+Z$'), 'Z');
}

/// Lazily closes every finished league week up to the week containing [now].
void processWeeks(Database db, DateTime now) {
  final current = weekStartOf(now);
  final row = db.select("SELECT value FROM meta WHERE key='week'");
  if (row.isEmpty) {
    db.execute("INSERT INTO meta VALUES ('week', ?)", [iso(current)]);
    return;
  }
  var w = DateTime.parse(row.first['value'] as String);
  if (!w.isBefore(current)) return;
  db.execute('BEGIN IMMEDIATE');
  try {
    // Re-check inside the write lock; another request may have finished it.
    w = DateTime.parse(
        db.select("SELECT value FROM meta WHERE key='week'").first['value'] as String);
    var n = 0;
    while (w.isBefore(current) && n++ < 520) {
      _closeWeek(db, iso(w));
      w = w.add(const Duration(days: 7));
    }
    if (w.isBefore(current)) w = current; // shortcut: >10 idle years collapse into one jump
    db.execute("UPDATE meta SET value=? WHERE key='week'", [iso(w)]);
    db.execute('COMMIT');
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
}

void _closeWeek(Database db, String week) {
  final tiers = <int, List<String>>{}; // ranked active user ids per tier
  for (final r in db.select(
      'SELECT u.id, u.tier FROM users u JOIN league_xp x ON x.user_id=u.id '
      'WHERE x.week=? AND x.xp>0 ORDER BY x.xp DESC, u.created_at, u.id',
      [week])) {
    (tiers[r['tier'] as int] ??= []).add(r['id'] as String);
  }
  final active = <String>{};
  for (final e in tiers.entries) {
    final t = e.key, ids = e.value, n = ids.length;
    for (var i = 0; i < n; i++) {
      active.add(ids[i]);
      var change = 'stayed', nt = t;
      if (i < promoteTop && t < maxTier) {
        change = 'promoted';
        nt = t + 1;
      } else if (n > promoteTop + demoteBottom && i >= n - demoteBottom && t > 0) {
        change = 'demoted';
        nt = t - 1;
      }
      db.execute(
          'UPDATE users SET tier=?, last_week=?, last_tier=?, last_rank=?, last_change=? WHERE id=?',
          [nt, week, t, i + 1, change, ids[i]]);
    }
  }
  // Everyone else was inactive that week: drop one tier.
  for (final r in db.select('SELECT id FROM users WHERE tier>0')) {
    if (!active.contains(r['id'])) {
      db.execute('UPDATE users SET tier=tier-1 WHERE id=?', [r['id']]);
    }
  }
}
