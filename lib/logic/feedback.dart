import 'checker.dart';

/// Explains what is wrong with an answer without giving the answer away, so the learner can fix it.
/// Also used after the answer is shown, to name the kind of mistake.

const _genderPairs = [
  ('o', 'a'), ('os', 'as'), ('um', 'uma'), ('uns', 'umas'), ('do', 'da'), ('dos', 'das'), ('no', 'na'), ('nos', 'nas'), //
  ('ao', 'à'), ('pelo', 'pela'), ('este', 'esta'), ('esse', 'essa'), ('aquele', 'aquela'), ('meu', 'minha'), ('teu', 'tua'), //
  ('seu', 'sua'), ('dois', 'duas'), ('obrigado', 'obrigada'), ('todo', 'toda'),
];
const _ser = {'sou', 'és', 'é', 'somos', 'são', 'era', 'eram', 'ser'};
const _estar = {'estou', 'estás', 'está', 'estamos', 'estão', 'estava', 'estavam', 'estar'};

List<String> _words(String s) => normalize(s).split(' ').where((w) => w.isNotEmpty).toList();

/// The accepted answer that shares the most words with [input].
String closestAnswer(String input, List<String> accepted) {
  final have = _words(input);
  var best = accepted.first, bestScore = -1.0;
  for (final a in accepted) {
    final want = _words(a), left = [...have];
    if (want.isEmpty) continue;
    final hit = want.where(left.remove).length;
    final score = hit * 2 / (want.length + have.length);
    if (score > bestScore) (best, bestScore) = (a, score);
  }
  return best;
}

bool _sameStem(String a, String b) {
  if (a.length < 3 || b.length < 3) return false;
  var n = 0;
  while (n < a.length && n < b.length && a[n] == b[n]) {
    n++;
  }
  return n >= 2 && n >= (a.length < b.length ? a.length : b.length) - 3 && n * 2 >= a.length;
}

String? errorHint(String input, List<String> accepted, {bool portuguese = true}) {
  if (accepted.isEmpty) return null;
  final got = _words(input), want = _words(closestAnswer(input, accepted));
  if (got.isEmpty || want.isEmpty) return null;

  final extra = [...got], missing = <String>[];
  for (final w in want) {
    if (!extra.remove(w)) missing.add(w);
  }
  if (missing.isEmpty && extra.isEmpty) return 'All the words are right. Check the word order.';

  if (portuguese) {
    for (final w in extra) {
      if (w.length > 4 && RegExp(r'(ando|endo|indo)$').hasMatch(w) && missing.contains('a')) {
        return 'In Portugal, “I am doing” is estar a + the infinitive (estou a comer), without -ndo.';
      }
      if (_ser.contains(w) && missing.any(_estar.contains) || _estar.contains(w) && missing.any(_ser.contains)) {
        return 'Ser or estar? Ser is for what something is, estar for where or how it is now.';
      }
      for (final (m, f) in _genderPairs) {
        if (w == m && missing.contains(f)) return 'Check the gender: “$w” is masculine, and this needs the feminine.';
        if (w == f && missing.contains(m)) return 'Check the gender: “$w” is feminine, and this needs the masculine.';
      }
    }
  }
  for (final w in extra) {
    for (final m in missing) {
      if (portuguese && w.length > 3 && endingDiffers(stripAccents(w), stripAccents(m))) return 'Right word, wrong form: check the ending of “$w”.';
      if (levenshtein(w, m) == 1 && w.length > 3) return 'Check the spelling of “$w”.';
      if (_sameStem(w, m)) return 'Right word, wrong form: check the ending of “$w”.';
    }
  }
  if (extra.isEmpty) return missing.length == 1 ? 'One word is missing.' : '${missing.length} words are missing.';
  if (missing.isEmpty) return extra.length == 1 ? 'There is one word too many.' : 'There are ${extra.length} words too many.';
  if (extra.length == 1 && want.length > 1) return 'Almost: “${extra.first}” is not the right word.';
  final ok = want.length - missing.length;
  if (want.length < 2) return null;
  return ok == 0 ? null : '$ok of ${want.length} words are right.';
}
