import '../models.dart';

enum Verdict { correct, accentsOff, typo, wrong }

const _from = 'áàâãäéèêëíìîïóòôõöúùûüç';
const _to = 'aaaaaeeeeiiiiooooouuuuc';

String stripAccents(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = _from.indexOf(c);
    b.write(i < 0 ? c : _to[i]);
  }
  return b.toString();
}

/// English contractions -> full forms so "I'm" == "I am". Applied to both sides.
String expandContractions(String s) => s
    .toLowerCase()
    .replaceAll('’', "'")
    .replaceAll("can't", 'can not')
    .replaceAll('cannot', 'can not')
    .replaceAll("won't", 'will not')
    .replaceAll("let's", 'let us')
    .replaceAllMapped(RegExp(r"\b(\w+)n't\b"), (m) => '${m[1]} not')
    .replaceAllMapped(RegExp(r"\bi'm\b"), (_) => 'i am')
    .replaceAllMapped(RegExp(r"\b(\w+)'re\b"), (m) => '${m[1]} are')
    .replaceAllMapped(RegExp(r"\b(\w+)'ll\b"), (m) => '${m[1]} will')
    .replaceAllMapped(RegExp(r"\b(\w+)'ve\b"), (m) => '${m[1]} have')
    .replaceAllMapped(RegExp(r"\b(\w+)'d\b"), (m) => '${m[1]} would')
    .replaceAllMapped(RegExp(r"\b(it|he|she|that|there|what|here|who|where|how)'s\b"), (m) => '${m[1]} is');

/// Lowercase, expand contractions, drop punctuation (hyphens become spaces), collapse spaces.
String normalize(String s) => expandContractions(s)
    .replaceAll("'", '')
    .replaceAll('`', '')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

int levenshtein(String a, String b) {
  var prev = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = [i, ...List.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final c = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + c].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// [typos]: accept one wrong/missing/extra letter in answers longer than 4 characters (typed answers only).
Verdict checkAnswer(String input, List<String> accepted, {bool typos = true}) {
  if (accepted.contains(input.trim())) return Verdict.correct; // exact (e.g. emoji)
  final n = normalize(input);
  if (n.isEmpty) return Verdict.wrong;
  final acc = accepted.map(normalize).toList();
  if (acc.contains(n)) return Verdict.correct;
  final s = stripAccents(n);
  if (acc.any((a) => stripAccents(a) == s)) return Verdict.accentsOff;
  if (typos && acc.any((a) => a.length > 4 && levenshtein(stripAccents(a), s) <= 1)) return Verdict.typo;
  return Verdict.wrong;
}

/// Lenient speech check: at least 70% of the expected words were heard.
bool speechMatches(String heard, List<String> accepted) {
  List<String> words(String t) => stripAccents(normalize(t)).split(' ').where((w) => w.isNotEmpty).toList();
  for (final a in accepted) {
    final want = words(a);
    if (want.isEmpty) continue;
    final got = words(heard);
    var hit = 0;
    for (final w in want) {
      if (got.remove(w)) hit++;
    }
    if (hit / want.length >= .7) return true;
  }
  return false;
}

/// Grades an answer for any exercise type.
Verdict judge(Exercise ex, String answer) => switch (ex.type) {
      ExType.match => Verdict.correct,
      ExType.speak => speechMatches(answer, ex.answers) ? Verdict.correct : Verdict.wrong,
      ExType.type || ExType.listenType => checkAnswer(answer, ex.answers),
      _ => checkAnswer(answer, ex.answers, typos: false),
    };

/// Word-by-word result of a speaking try against the closest accepted answer:
/// each expected word as written, and whether it was heard.
List<(String, bool)> speechWords(String heard, List<String> accepted) {
  String key(String w) => stripAccents(normalize(w));
  var best = <(String, bool)>[];
  var bestScore = -1.0;
  for (final answer in accepted) {
    final got = key(heard).split(' ').toList();
    final words = [
      for (final w in answer.split(RegExp(r'\s+')))
        if (key(w).isNotEmpty) (w, key(w).split(' ').map(got.remove).toList().every((hit) => hit)),
    ];
    if (words.isEmpty) continue;
    final score = words.where((w) => w.$2).length / words.length;
    if (score > bestScore) {
      best = words;
      bestScore = score;
    }
  }
  return best;
}
