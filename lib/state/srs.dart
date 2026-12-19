import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Leitner-box spaced repetition. One schedule per word (key = vocab `pt`), stored as JSON under
/// the `srs` prefs key so the account sync carries it along.
const srsKey = 'srs';
const srsIntervalDays = [0, 1, 2, 4, 8, 16, 32]; // days until due, per box 0..6

class SrsCard {
  final int box, due; // due = ms since epoch
  const SrsCard(this.box, this.due);
}

Map<String, SrsCard> srsDecode(String? s) {
  final out = <String, SrsCard>{};
  try {
    final m = jsonDecode(s ?? '{}');
    if (m is Map) {
      m.forEach((k, v) {
        if (v is List && v.length == 2 && v[0] is int && v[1] is int) out['$k'] = SrsCard((v[0] as int).clamp(0, 6), v[1] as int);
      });
    }
  } catch (_) {}
  return out;
}

String srsEncode(Map<String, SrsCard> m) => jsonEncode({for (final e in m.entries) e.key: [e.value.box, e.value.due]});

/// Right moves up a box, wrong drops back to box 0 (due now). A missing card counts as new.
SrsCard srsGrade(SrsCard? c, bool right, DateTime now) {
  final box = right ? ((c?.box ?? 0) + 1).clamp(1, 6) : 0;
  return SrsCard(box, now.add(Duration(days: srsIntervalDays[box])).millisecondsSinceEpoch);
}

int srsDueCount(Iterable<String> deck, Map<String, SrsCard> s, DateTime now) =>
    deck.where((k) => s[k] != null && s[k]!.due <= now.millisecondsSinceEpoch).length;

/// Due cards first (most overdue first), then new ones (at most [maxNew]), [size] in total.
List<String> srsPick(List<String> deck, Map<String, SrsCard> s, DateTime now, {int size = 15, int maxNew = 10}) {
  final t = now.millisecondsSinceEpoch;
  final due = [for (final k in deck) if (s[k] != null && s[k]!.due <= t) k]..sort((a, b) => s[a]!.due.compareTo(s[b]!.due));
  final fresh = [for (final k in deck) if (s[k] == null) k].take(maxNew);
  return [...due, ...fresh].take(size).toList();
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

Future<Map<String, SrsCard>> srsLoad() async => srsDecode((await SharedPreferences.getInstance()).getString(srsKey));

Future<void> srsSave(Map<String, SrsCard> m) async => (await SharedPreferences.getInstance()).setString(srsKey, srsEncode(m));
