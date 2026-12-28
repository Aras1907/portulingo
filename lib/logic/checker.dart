import 'pronunciation.dart';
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

final _normalized = <String, String>{};

/// Lowercase, expand contractions, drop punctuation (hyphens become spaces), collapse spaces.
/// Remembered, because building one lesson asks for every course word several times.
String normalize(String s) {
  final seen = _normalized[s];
  if (seen != null) return seen;
  if (_normalized.length > 20000) _normalized.clear();
  return _normalized[s] = _normalize(s);
}

String _normalize(String s) => expandContractions(s)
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

bool _vowel(String c) => 'aeiou'.contains(c);

/// Whether two words, given without accents, differ only in a Portuguese ending: gato/gata, falo/fala, casa/casas, falas/falam.
bool endingDiffers(String a, String b) {
  if (a.length > b.length) return endingDiffers(b, a);
  if (b.length == a.length + 1) return b.startsWith(a) && 'smru'.contains(b[a.length]);
  if (a.length != b.length || a.length < 2) return false;
  final n = a.length;
  if (a.substring(0, n - 1) == b.substring(0, n - 1)) {
    return a != b && (_vowel(a[n - 1]) && _vowel(b[n - 1]) || 'sm'.contains(a[n - 1]) && 'sm'.contains(b[n - 1]));
  }
  // gatos/gatas, falam/falem
  return a[n - 1] == b[n - 1] && 'sm'.contains(a[n - 1]) && a.substring(0, n - 2) == b.substring(0, n - 2) && _vowel(a[n - 2]) && _vowel(b[n - 2]);
}

/// Whether one letter of difference is a slip of the finger. In o/a, um/uma, gato/gata or este/esse that letter
/// is the grammar being learned, so it is a mistake.
bool _isSlip(String want, String got, bool portuguese) {
  if (levenshtein(want, got) > 1) return false;
  final w = want.split(' '), g = got.split(' ');
  if (w.length != g.length) return true; // a missing or extra space
  for (var i = 0; i < w.length; i++) {
    if (w[i] == g[i]) continue;
    if (w[i].length <= 3) return false;
    if (portuguese && (endingDiffers(w[i], g[i]) || w[i].replaceFirst('st', 'ss') == g[i].replaceFirst('st', 'ss'))) return false;
  }
  return true;
}

/// [typos]: accept one wrong/missing/extra letter in answers longer than 4 characters (typed answers only).
/// [portuguese]: the answer is in Portuguese, where a different ending is a mistake and not a typo.
Verdict checkAnswer(String input, List<String> accepted, {bool typos = true, bool portuguese = true}) {
  if (accepted.contains(input.trim())) return Verdict.correct; // exact (e.g. emoji)
  final n = normalize(input);
  if (n.isEmpty) return Verdict.wrong;
  final acc = accepted.map(normalize).toList();
  if (acc.contains(n)) return Verdict.correct;
  final s = stripAccents(n);
  if (acc.any((a) => stripAccents(a) == s)) return Verdict.accentsOff;
  if (typos && acc.any((a) => a.length > 4 && _isSlip(stripAccents(a), s, portuguese))) return Verdict.typo;
  return Verdict.wrong;
}

final _article = RegExp(r'^(o|a|os|as|um|uma)\s+', caseSensitive: false);

/// A course word without its article: "a casa" becomes "casa".
String coreWord(String pt) => pt.replaceFirst(_article, '');

/// Lenient speech check: at least 70% of the expected words were said.
bool speechMatches(String heard, List<String> accepted) {
  final words = speechWords(heard, accepted);
  return words.isNotEmpty && _share(words) >= .7;
}

/// Grades an answer for any exercise type.
Verdict judge(Exercise ex, String answer) => switch (ex.type) {
      ExType.match => Verdict.correct,
      ExType.speak => speechMatches(answer, ex.answers) ? Verdict.correct : Verdict.wrong,
      ExType.type || ExType.listenType => checkAnswer(answer, ex.answers, portuguese: ex.prompt != typeEnPrompt),
      _ => checkAnswer(answer, ex.answers, typos: false),
    };

/// Word-by-word result of a speaking try against the closest accepted answer: each expected word as written,
/// and whether it was said. [heard] has a line per listen; a word counts if any of them heard it.
List<(String, bool)> speechWords(String heard, List<String> accepted) {
  var best = <(String, bool)>[];
  for (final answer in accepted) {
    final tries = [for (final line in heard.split('\n')) wordsSaid(line, answer)];
    final words = [for (final (i, w) in tries.first.indexed) (w.$1, tries.any((t) => t[i].$2))];
    if (words.isNotEmpty && (best.isEmpty || _share(words) > _share(best))) best = words;
  }
  return best;
}

double _share(List<(String, bool)> words) => words.where((w) => w.$2).length / words.length;

/// The line of [heard] that fits best, to show the learner.
String clearestHearing(String heard, List<String> accepted) {
  int hits(String line) => speechWords(line, accepted).where((w) => w.$2).length;
  return heard.split('\n').reduce((a, b) => hits(b) > hits(a) ? b : a);
}
