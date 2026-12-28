import 'dart:math';
import '../data/verbs.dart';
import '../models.dart';
import 'checker.dart';

/// Start of the keys of these exercises. They are not course items, so they stay out of the mistakes list.
const verbKey = 'verbo:';

const _subject = ['eu', 'tu', 'ela', 'nós', 'eles'], _subjectEn = ['I', 'you', 'she', 'we', 'they'];

String _capital(String s) => s[0].toUpperCase() + s.substring(1);

/// One gap to fill with [verb] in [tense]. The English line makes only one form right.
Exercise verbExercise(Verb verb, Tense tense, int person, Random r) {
  final forms = verb.forms(tense), answer = tense == Tense.command ? forms.first : forms[person];
  final pt = _subject[person], en = _subjectEn[person];
  final third = person == 2, plural = person == 1 || person > 2;
  final be = person == 0 ? 'am' : third ? 'is' : 'are';
  final now = verb.en == 'be' ? be : verb.pt == 'poder' ? 'can' : third ? verb.en3 : verb.en;
  final past = verb.en == 'be' && plural ? 'were' : verb.enPast;
  final (before, gloss) = switch (tense) {
    Tense.present => ('${_capital(pt)} ', '$en $now ${verb.restEn}.'),
    Tense.now => ('Agora $pt ', 'Right now $en $be ${verb.enIng} ${verb.restEn}.'),
    Tense.past => ('Ontem $pt ', 'Yesterday $en $past ${verb.restEn}.'),
    Tense.imperfect => ('Antes $pt ', 'Before, $en used to ${verb.en} ${verb.restEn}.'),
    Tense.future => ('Amanhã $pt ', 'Tomorrow $en $be going to ${verb.en} ${verb.restEn}.'),
    Tense.command => ('', '${verb.en} ${verb.restEn}, please. (to a friend)'),
    Tense.subjunctive => ('Espero que $pt ', 'I hope that $en $now ${verb.restEn}.'),
  };
  final after = tense == Tense.command ? ' ${verb.rest}, por favor.' : ' ${verb.rest}.';
  // Wrong choices: the same tense for someone else, and the same person in another tense.
  final wrong = <String>{};
  final others = [...forms]..shuffle(r);
  final times = [
    for (final t in Tense.values)
      if (t != Tense.command && t != tense) verb.forms(t)[tense == Tense.command ? 1 : person],
  ]..shuffle(r);
  for (final w in [...others.take(2), ...times, ...others.skip(2)]) {
    // answers are checked without accents, so "têm" cannot be a wrong choice for "tem"
    if (wrong.length < 3 && checkAnswer(w, [answer], typos: false) == Verdict.wrong) wrong.add(w);
  }
  String show(String w) => before.isEmpty ? _capital(w) : w;
  final said = '$before${show(answer)}$after';
  return Exercise(
      type: ExType.blank,
      prompt: tense.name,
      key: '$verbKey${verb.pt}:${tense.name}:$person',
      sentence: '${before}_____$after',
      gloss: _capital(gloss),
      speak: said,
      options: [show(answer), ...wrong.map(show)]..shuffle(r),
      answers: [show(answer)],
      display: said);
}

/// Twelve gaps in [tenses] (all of them when empty), with a different verb each time.
List<Exercise> verbDrill({List<Tense> tenses = const [], Verb? verb, Random? rng, int count = 12}) {
  final r = rng ?? Random();
  final ts = tenses.isEmpty ? Tense.values : tenses;
  bool fits(Verb v, Tense t) =>
      v.action ||
      switch (t) {
        Tense.present || Tense.subjunctive => true,
        Tense.imperfect => v.pt != 'ser',
        Tense.past || Tense.future => const {'ter', 'estar', 'precisar'}.contains(v.pt),
        Tense.now || Tense.command => false,
      };
  // "Espero que eu..." is not said: hoping for yourself takes the infinitive.
  List<int> people(Tense t) => t == Tense.command ? const [1] : t == Tense.subjunctive ? const [1, 2, 3, 4] : const [0, 1, 2, 3, 4];
  final pool = verb == null ? ([...verbs]..shuffle(r)) : [verb];
  final all = [
    for (var i = 0; i < pool.length; i++)
      for (final t in verb == null ? [ts[i % ts.length]] : ts)
        if (fits(pool[i], t))
          for (final p in verb == null ? [people(t)[r.nextInt(people(t).length)]] : people(t)) (pool[i], t, p),
  ]..shuffle(r);
  return [for (final (v, t, p) in all.take(count)) verbExercise(v, t, p, r)];
}
