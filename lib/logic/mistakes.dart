import 'package:flutter/services.dart';

import '../data/dictionary.dart';
import 'checker.dart';
import 'pronunciation.dart';

/// Common Portuguese words with a short English meaning, for words the course doesn't teach.
class Meanings {
  static Map<String, String>? _all;

  static Future<void> load() async {
    if (_all != null) return;
    try {
      _all = parse(await rootBundle.loadString('assets/words.txt'));
    } catch (_) {} // the course's own dictionary still works
  }

  static Map<String, String> parse(String file) => {
        for (final line in file.split('\n'))
          if (line.split('\t') case [final word, final meaning]) word: meaning,
      };

  /// What [word] means, from the course or the bigger list, or null.
  static String? of(String word) {
    final w = _bare(word);
    return hintFor(w)?.replaceAll(_note, '') ?? _all?[w];
  }
}

final _note = RegExp(r'\s*\([^)]*:[^)]*\)'); // "(idiom: meaning)"
final _edges = RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true);
String _bare(String w) => w.toLowerCase().replaceAll(_edges, '');

/// One thing that went wrong: the word or words to say, what they sounded like, and how to say them.
class Mistake {
  final String expected;
  final String? meaning;

  /// The Portuguese it sounded like, or null when nothing like it was heard.
  final String? heard;
  final String? heardMeaning;
  final List<String> tips;

  /// Close enough to count as said, but it could be taken for the other word.
  final bool passed;
  const Mistake(this.expected, this.meaning, this.heard, this.heardMeaning, this.tips, {this.passed = false});
}

/// Explains the missed words of a try, in order. [heard] has a line per listen, as in [speechWords].
List<Mistake> explainMistakes(String heard, List<String> accepted) {
  final words = speechWords(heard, accepted);
  final text = words.map((w) => w.$1).join(' ');
  final close = matchWords(clearestHearing(heard, [text]), text);
  if (close.length != words.length) return const [];

  // Words that were all said by one of the listens don't own what this one heard.
  final taken = {for (final (i, w) in close.indexed) if (words[i].$2 && w.heard != null) w.heard!};
  final out = <Mistake>[];
  for (var i = 0; i < words.length; i++) {
    if (words[i].$2) {
      final w = words[i].$1.replaceAll(_edges, ''), other = close[i].word?.replaceAll(_edges, '');
      final heardRight = heard.split('\n').any((line) => line.split(' ').any((x) => soundKey(x) == soundKey(w)));
      if (other == null || heardRight || !_oneSoundApart(soundKey(other), soundKey(w))) continue;
      if (Meanings.of(other) case final m? when m != Meanings.of(w)) out.add(Mistake(w, hintFor(w), other, m, pronunciationTips(w, other), passed: true));
      continue;
    }
    var j = i;
    final at = close[i].heard;
    // Neighbours that melted into one word are explained together.
    while (at != null && j + 1 < words.length && !words[j + 1].$2 && close[j + 1].heard == at) {
      j++;
    }
    final expected = [for (var x = i; x <= j; x++) words[x].$1.replaceAll(_edges, '')].join(' ');
    var sounded = at == null || taken.contains(at) ? null : close[i].word?.replaceAll(_edges, '');
    if (sounded != null && soundKey(sounded) == soundKey(expected)) sounded = null;
    out.add(Mistake(
      expected,
      j == i ? hintFor(expected) : [for (var x = i; x <= j; x++) hintFor(words[x].$1) ?? '…'].join(' · '),
      sounded,
      sounded == null ? null : Meanings.of(sounded),
      pronunciationTips(expected, sounded),
    ));
    i = j;
  }
  return out;
}

/// "pato" and "gato", but not "do" and "rápido": words a listener could really mix up.
bool _oneSoundApart(String a, String b) =>
    a.length == b.length && a.length > 2 && [for (var i = 0; i < a.length; i++) if (a[i] != b[i]) i].length == 1;

// ---------- tips ----------

/// One sound of a written word: its letters and an id that says how Lisbon pronounces them.
typedef _Sound = (String letters, String id);

const _tips = {
  'ão': '“ão”: say “ow” as in “how”, but let the air out through your nose. Your lips stay open at the end.',
  'ãe': '“ãe”: say “eye” through your nose, as in “mãe”.',
  'õe': '“õe”: say “oy” as in “boy”, but through your nose.',
  'em': 'Final “em”: say “ay” as in “day” through your nose. Don\'t close your lips for the “m”.',
  'am': 'Final “am”: a short, weak “ow” through your nose. Don\'t close your lips for the “m”.',
  'nasal': '“{x}”: the “m” or “n” is not a sound of its own. Send the vowel before it through your nose.',
  'ã': '“ã”: a short “uh” through your nose, with no “n” after it.',
  'nh': '“nh”: like “ny” in “canyon”, with the middle of your tongue against the roof of your mouth.',
  'lh': '“lh”: like “lli” in “million”, with the middle of your tongue against the roof of your mouth.',
  'sh': '“{x}”: say “sh” as in “shoe”.',
  'zh': '“{x}”: say the “s” of “pleasure”, a soft buzzing “sh”.',
  's-end': 'The “{x}” that ends this syllable sounds like “sh” in Portugal, not like “s”.',
  'z': '“{x}”: make it buzz, like “z” in “zoo”.',
  's': '“{x}”: a clear “s” as in “sun”, with no buzz.',
  'R': '“{x}”: the strong Portuguese R. Make it at the back of your throat, like a French “r” or a soft gargle.',
  'r': '“r”: tap the tip of your tongue once behind your top teeth, like the “tt” in American “butter”.',
  'l-end': 'Final “l”: a dark “l” as in “full”, with the back of your tongue raised.',
  'l': '“l”: touch just behind your top teeth with the tip of your tongue and keep your voice on.',
  't': '“t”: put the tip of your tongue on your top teeth and release it without a puff of air.',
  'd': '“d”: put the tip of your tongue on your top teeth, softer than in English. It never sounds like “j”.',
  'p': '“p”: close your lips and open them without a puff of air, or it can sound like “b”.',
  'b': '“b”: close both lips fully and use your voice.',
  'k': '“{x}”: a hard “k” from the back of your mouth, without a puff of air.',
  'g': '“{x}”: a hard “g” as in “go”, with your voice on.',
  'f': '“f”: top teeth on your bottom lip, only air and no voice.',
  'v': '“v”: top teeth on your bottom lip, with your voice on. Don\'t close your lips, or it becomes “b”.',
  'm': '“m”: close your lips and hum.',
  'n': '“n”: put the tip of your tongue on your top teeth and hum.',
  'e-end': 'The final “e” is almost silent. Stop on the consonant before it.',
  'e-weak': 'The “e” without stress nearly disappears. Pass over it quickly.',
  'o-weak': 'The “o” without stress sounds like a short “oo”, as in “book”.',
  'a-weak': 'The “a” without stress is a short “uh”, like the “a” in “sofa”.',
  'á': '“{x}”: open your mouth wide, as in “father”, and hold it: this is the stressed syllable.',
  'a-closed': '“{x}”: before “m” or “n” it is closed, like “u” in “but”, and stressed here.',
  'é': '“é”: open, like “e” in “bed”, and stressed.',
  'ê': '“ê”: closed, like the start of “ay” in “day”, and stressed.',
  'ó': '“ó”: open, like “o” in “thought”, and stressed.',
  'ô': '“ô”: closed, with rounded lips, like the start of “o” in “go”, and stressed.',
  'e': '“e”: this is the stressed syllable, so say it long and clear.',
  'o': '“o”: this is the stressed syllable, so say it long and clear with rounded lips.',
  'i': '“{x}”: “ee” as in “see”, with your lips spread.',
  'u': '“{x}”: “oo” as in “moon”, with your lips rounded.',
  'ei': '“ei”: close to “ay” in “day”.',
  'ou': '“ou”: one closed “oh”, without gliding to “oo”.',
  'ai': '“ai”: like “eye”.',
  'oi': '“oi”: like “oy” in “boy”.',
  'au': '“au”: like “ow” in “how”.',
  'eu': '“eu”: “eh” gliding into “oo”, in one syllable.',
};

/// Sounds that learners most often get wrong, hardest first: for words where nothing similar was heard.
const _hard = ['ão', 'õe', 'ãe', 'lh', 'nh', 'R', 's-end', 'em', 'nasal', 'ã', 'zh', 'e-end', 'o-weak', 'sh', 'r', 'e-weak', 'z', 'a-weak'];

final _units = RegExp(
  r'ão|ãe|õe|(?:em|am|ém)$|[aeiouáéíóúâêô][mn](?![aeiouáéíóúâêôãõh])|nh|lh|ch|rr|ss|ç|qu(?=[eiéêí])|gu(?=[eiéêí])|'
  r'ei|éi|ui|ou|ai|oi|ói|au|eu|éu|.',
);
final _gap = RegExp(r'[\s-]+');
const _vowels = 'aeiouáéíóúâêôãõà';

/// Little words that are never stressed.
const _weakWords = {'o', 'a', 'os', 'as', 'e', 'de', 'do', 'da', 'dos', 'das', 'no', 'na', 'nos', 'nas', 'ao', 'aos', 'que', 'se', 'me', 'te', 'lhe', 'por', 'para', 'um'};

/// The sounds of one word as said in Lisbon. A rule of thumb for tips, not a full transcription.
List<_Sound> soundsOf(String word) {
  final w = _bare(word), parts = [for (final m in _units.allMatches(w)) (m[0]!, m.start)];
  bool vowel(String s) => s.isNotEmpty && _vowels.contains(s[0]);
  final nuclei = [for (final (i, p) in parts.indexed) if (vowel(p.$1)) i];

  // Which part is stressed: the one with an accent, else the last or the one before it.
  var stressed = -1;
  if (!_weakWords.contains(w) && nuclei.isNotEmpty) {
    final marked = nuclei.where((i) => RegExp('[áéíóúâêô]').hasMatch(parts[i].$1));
    final nasal = nuclei.where((i) => RegExp('[ãõ]').hasMatch(parts[i].$1));
    if (marked.isNotEmpty) {
      stressed = marked.first;
    } else if (nasal.isNotEmpty) {
      stressed = nasal.last;
    } else {
      final early = RegExp(r'([aeo]s?|am|em|ens)$').hasMatch(w) && !RegExp(r'([aeo][iu]s?)$').hasMatch(w);
      stressed = early && nuclei.length > 1 ? nuclei[nuclei.length - 2] : nuclei.last;
    }
  }

  final out = <_Sound>[];
  for (final (i, (p, at)) in parts.indexed) {
    final next = at + p.length < w.length ? w[at + p.length] : '', before = at > 0 ? w[at - 1] : '';
    final last = next.isEmpty, tonic = i == stressed;
    final id = switch (p) {
      'ão' || 'ãe' || 'õe' || 'nh' || 'lh' || 'ã' => p,
      'em' || 'ém' when last => 'em',
      'am' when last && !tonic => 'am',
      'éi' => 'ei',
      'ói' => 'oi',
      'éu' => 'eu',
      'ei' || 'ou' || 'ai' || 'oi' || 'au' || 'eu' => p,
      _ when p.length == 2 && vowel(p) => 'nasal',
      'ch' => 'sh',
      'rr' => 'R',
      'ss' || 'ç' => 's',
      'qu' || 'q' || 'k' => 'k',
      'gu' => 'g',
      'c' => 'eiéêí'.contains(next) && !last ? 's' : 'k',
      'g' => 'eiéêí'.contains(next) && !last ? 'zh' : 'g',
      'j' => 'zh',
      'x' => at == 0 ? 'sh' : '', // several sounds inside a word
      'z' => last ? 's-end' : 'z',
      's' when last || !vowel(next) => 's-end',
      's' => before.isNotEmpty && vowel(before) ? 'z' : 's',
      'r' => at == 0 || before == 'n' || before == 'l' ? 'R' : 'r',
      'l' => last || !vowel(next) ? 'l-end' : 'l',
      't' || 'd' || 'p' || 'b' || 'f' || 'v' || 'm' || 'n' => p,
      'á' || 'à' => 'á',
      'e' when w == 'e' => 'i', // the word "and"
      'ui' => 'u',
      'é' || 'ê' || 'ó' || 'ô' => p,
      'í' || 'i' || 'y' => 'i',
      'ú' || 'u' => 'u',
      'a' || 'â' => !tonic ? 'a-weak' : p == 'â' || 'mn'.contains(next) && !last ? 'a-closed' : 'á',
      'e' when tonic => 'e',
      'e' => (last || w.endsWith('es') && at == w.length - 2) && w.length > 1 ? 'e-end' : 'e-weak',
      'o' => tonic ? 'o' : 'o-weak',
      _ => '', // h is silent
    };
    if (id.isNotEmpty) out.add((p, id));
  }
  return out;
}

/// Up to two tips on how to say [expected], about the sounds that differ from what was [heard].
List<String> pronunciationTips(String expected, String? heard) {
  final want = [for (final w in expected.split(_gap)) ...soundsOf(w)];
  if (want.isEmpty) return const [];
  var off = <int>[];
  if (heard != null) {
    final got = [for (final w in heard.split(_gap)) ...soundsOf(w)];
    // Edit distance over sounds; walk back to find the ones that were replaced or dropped.
    final n = want.length, m = got.length;
    final d = [for (var i = 0; i <= n; i++) [for (var j = 0; j <= m; j++) i == 0 ? j : i]];
    for (var i = 1; i <= n; i++) {
      for (var j = 1; j <= m; j++) {
        final sub = d[i - 1][j - 1] + (want[i - 1].$2 == got[j - 1].$2 ? 0 : 1);
        final skip = 1 + (d[i - 1][j] < d[i][j - 1] ? d[i - 1][j] : d[i][j - 1]);
        d[i][j] = sub < skip ? sub : skip;
      }
    }
    for (var i = n, j = m; i > 0;) {
      if (j > 0 && d[i][j] == d[i - 1][j - 1] + (want[i - 1].$2 == got[j - 1].$2 ? 0 : 1)) {
        if (want[i - 1].$2 != got[j - 1].$2) off.insert(0, i - 1);
        i--;
        j--;
      } else if (d[i][j] == d[i - 1][j] + 1) {
        off.insert(0, i - 1);
        i--;
      } else {
        j--;
      }
    }
    // Everything was different: which sound to blame is a guess, so name the hard ones.
    if (off.length > 2 && off.length > want.length * .6) off = [];
  }
  final tips = <String>{};
  void add(_Sound s) {
    if (_tips[s.$2] case final t? when tips.length < 2) tips.add(t.replaceAll('{x}', s.$1));
  }

  for (final i in off) {
    add(want[i]);
  }
  if (tips.isEmpty) {
    for (final id in _hard) {
      for (final s in want) {
        if (s.$2 == id) add(s);
      }
    }
  }
  if (tips.isEmpty) add(want.first);
  return tips.toList();
}
