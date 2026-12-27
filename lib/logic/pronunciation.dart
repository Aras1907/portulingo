import 'dart:math';

import '../data/dictionary.dart';
import 'checker.dart';

/// Compares what the recognizer heard with the sentence to say, by sound instead of spelling.
///
/// Spelling differences that sound alike never count ("Vale Verde" / "valverde"), and a small slip inside a
/// word is forgiven. But if the word heard is another real word of the course, such as "galo" for "gato" or
/// "obrigada" for "obrigado", it is a mistake.

final _words = {for (final k in hints.keys) if (!k.contains(' ')) k};
const _slack = .26; // share of a word's sounds that may differ

final _rules = [
  for (final (from, to) in const [
    ('ç', 's'), ('ch', 'x'), ('lh', 'L'), ('nh', 'N'), ('ph', 'f'), //
    ('qu(?=[ei])', 'k'), ('q', 'k'), ('c(?=[ei])', 's'), ('gu(?=[ei])', 'G'), ('g(?=[ei])', 'j'), ('c', 'k'), ('G', 'g'), //
    ('h', ''), ('z', 's'), ('w', 'v'), ('y', 'i'),
  ])
    (RegExp(from), to),
];
final _double = RegExp(r'(.)\1+'), _nasal = RegExp(r'n(?=[^aeiou]|$)'), _notSound = RegExp('[^a-z0-9ç]');

/// A rough spelling of how [word] sounds.
String soundKey(String word) {
  var w = stripAccents(word.toLowerCase().replaceAll('ç', 'ss')).replaceAll(_notSound, '');
  for (final (from, to) in _rules) {
    w = w.replaceAll(from, to);
  }
  return w.replaceAllMapped(_double, (m) => m[1]!).replaceAll(_nasal, 'm');
}

/// Each word of [expected], and whether it was said.
List<(String, bool)> wordsSaid(String heard, String expected) => [for (final m in matchWords(heard, expected)) (m.expected, m.said)];

/// A word to say, whether it was said, and the heard word in its place: which one ([heard]) and as written ([word]).
typedef WordMatch = ({String expected, bool said, int? heard, String? word});

List<WordMatch> matchWords(String heard, String expected) {
  final want = [for (final w in expected.split(RegExp(r'\s+'))) if (soundKey(w).isNotEmpty) w];
  final ws = [for (final w in want) soundKey(w)];
  final got = [for (final w in heard.split(RegExp(r'\s+'))) if (soundKey(w).isNotEmpty) w];
  final hs = [for (final w in got) soundKey(w)];
  final a = ws.join(), b = hs.join();
  final ofA = [for (final (i, w) in ws.indexed) ...List.filled(w.length, i)];
  final ofB = [for (final (i, w) in hs.indexed) ...List.filled(w.length, i)];

  // Line the sounds of both sentences up, wherever the word breaks are.
  final cost = [for (var i = 0; i <= a.length; i++) List.filled(b.length + 1, i)];
  for (var j = 0; j <= b.length; j++) {
    cost[0][j] = j;
  }
  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      cost[i][j] = min(cost[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1), min(cost[i - 1][j], cost[i][j - 1]) + 1);
    }
  }
  final errors = List.filled(ws.length, 0);
  final shared = [for (final _ in ws) <int, int>{}]; // per expected word: heard word -> sounds in common
  final facing = [for (final _ in ws) <int, int>{}]; // the same, but also counting sounds said in place of others
  var i = a.length, j = b.length;
  while (i > 0) {
    if (j > 0 && cost[i][j] == cost[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)) {
      final w = ofA[i - 1];
      facing[w].update(ofB[j - 1], (n) => n + 1, ifAbsent: () => 1);
      if (a[i - 1] == b[j - 1]) {
        shared[w].update(ofB[j - 1], (n) => n + 1, ifAbsent: () => 1);
      } else {
        errors[w]++;
      }
      i--;
      j--;
    } else if (cost[i][j] == cost[i - 1][j] + 1) {
      errors[ofA[i - 1]]++;
      i--;
    } else {
      if (i < a.length && ofA[i - 1] == ofA[i]) errors[ofA[i]]++;
      j--;
    }
  }

  bool said(int w) {
    final on = shared[w].keys;
    if (on.isEmpty) return false;
    // The same sounds, perhaps split into words differently.
    final group = [for (var x = 0; x < ws.length; x++) if (shared[x].keys.any(shared[w].containsKey)) x];
    if (ws.sublist(group.first, group.last + 1).join() == hs.sublist(on.reduce(min), on.reduce(max) + 1).join()) return true;
    final main = on.reduce((x, y) => shared[w][y]! > shared[w][x]! ? y : x);
    final word = got[main].toLowerCase().replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '');
    if (hs[main] != ws[w] && _words.contains(word)) return false;
    return errors[w] <= _slack * ws[w].length;
  }

  int? place(int w) {
    final by = shared[w].isNotEmpty ? shared[w] : facing[w];
    return by.isEmpty ? null : by.keys.reduce((x, y) => by[y]! > by[x]! ? y : x);
  }

  return [
    for (var w = 0; w < want.length; w++)
      if (place(w) case final at) (expected: want[w], said: said(w), heard: at, word: at == null ? null : got[at])
  ];
}
