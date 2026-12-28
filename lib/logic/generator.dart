import 'dart:math';
import '../data/course.dart';
import '../data/pictures.dart';
import '../models.dart';
import '../state/app_state.dart';
import 'checker.dart';

final _edge = RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true);
List<String> tokens(String s) =>
    s.split(RegExp(r'\s+')).map((t) => t.replaceAll(_edge, '')).where((t) => t.isNotEmpty).toList();

/// Vocab and sentences available for review, up to and including [lesson].
(List<Vocab>, List<Sentence>) poolUpTo(Lesson lesson) {
  final i = allLessons.indexWhere((l) => l.id == lesson.id);
  final ls = allLessons.sublist(0, i + 1);
  return ([for (final l in ls) ...l.vocab], [for (final l in ls) ...l.sentences]);
}

Set<String> _known() {
  try {
    return app.known;
  } catch (_) {
    return const {}; // app not initialised (unit tests)
  }
}

/// The words the user has not marked as known. Known words are never brought back, even if nothing is left.
List<Vocab> _unknown(Iterable<Vocab> words) {
  final k = _known();
  return [for (final v in words) if (!k.contains(v.pt)) v];
}

/// Wrong choices come from unknown words too; early in the course, upcoming words fill the gap.
List<Vocab> _choices(List<Vocab> pool) {
  if (_known().isEmpty) return pool;
  final l = _unknown(pool);
  if (l.length >= 8) return l;
  final have = {for (final v in l) v.pt};
  for (final v in _unknown([for (final x in allLessons) ...x.vocab])) {
    if (l.length >= 8) break;
    if (have.add(v.pt)) l.add(v);
  }
  return l;
}

/// A test for whether Portuguese text contains a word or phrase marked as known.
bool Function(String) _usesKnown() {
  final k = [for (final w in _known()) ' ${normalize(coreWord(w))} '];
  if (k.isEmpty) return (_) => false;
  return (text) {
    final padded = ' ${normalize(text)} ';
    return k.any(padded.contains);
  };
}

/// Sentences made only of words the user still has to learn.
List<Sentence> _worth(List<Sentence> sentences) {
  final known = _usesKnown();
  return [for (final s in sentences) if (!known(s.pt.first)) s];
}

/// Words the user marked known are never shown. A lesson with no word left to learn is empty.
List<Exercise> generateLesson(Lesson lesson, [Random? rng]) {
  final (pv, ps) = poolUpTo(lesson);
  final fresh = _unknown(lesson.vocab);
  if (fresh.isEmpty) return const [];
  final before = _unknown(pv.where((x) => !lesson.vocab.contains(x)));
  return generate(
      newVocab: fresh, sentences: _worth(lesson.sentences), review: _dueFirst(before, rng ?? Random()), allVocab: _choices(pv), allSentences: ps, rng: rng, badge: true, ordered: true);
}

/// Shuffled, but the words closest to being forgotten lead, so a new lesson also refreshes them.
List<Vocab> _dueFirst(List<Vocab> words, Random r) {
  final l = [...words]..shuffle(r);
  try {
    final due = app.reviewWords(size: 8).toSet();
    return [...l.where((v) => due.contains(v.pt)), ...l.where((v) => !due.contains(v.pt))];
  } catch (_) {
    return l; // app not initialised (unit tests)
  }
}

/// New words are introduced by picks (NEW WORD badge) before any hard format (hear/type/speak), and
/// never more than two exercises of one type in a row.
List<Exercise> generate({
  required List<Vocab> newVocab,
  required List<Sentence> sentences,
  required List<Vocab> review,
  required List<Vocab> allVocab,
  required List<Sentence> allSentences,
  Random? rng,
  bool badge = false,
  bool ordered = false, // keep the order of [review]
}) {
  final r = rng ?? Random();
  final nv = [...newVocab];
  final rv = [...review];
  if (!ordered) rv.shuffle(r);
  final sn = [...sentences];
  Sentence sent(int i) => sn[i % sn.length];

  final intro = [for (var i = 0; i < nv.length && i < 7; i++) _pick(nv[i], allVocab, r, text: i >= 3, intro: badge)];
  final med = <Exercise>[], hard = <Exercise>[];
  if (nv.length > 3) hard.add(_listenPick(nv[3], allVocab, r));
  final pairSrc = [...nv, ...rv.take(5)];
  if (pairSrc.length >= 3) med.add(_match(pairSrc, r));
  if (sn.isNotEmpty) {
    med.add(_bank(sent(0), allSentences, true, r));
    med.add(_blank(sent(3), allSentences, r));
    med.add(_bank(sent(1), allSentences, false, r));
    if (r.nextInt(3) == 0) med.addAll([?_chat(r)]);
    med.add(_bank(sent(2), allSentences, true, r));
    hard.add(_listenType(sent(2)));
    hard.add(_tapHear(sent(1), allSentences, r));
    hard.add(_speak(sent(1)));
    hard.add(_type(sent(0)));
    hard.add(_speak(sent(3)));
  }
  if (rv.isNotEmpty) hard.insert(0, _listenPick(rv.first, allVocab, r));
  final full = intro.length > 5; // many new words: fewer old ones, so that a lesson stays within 20 steps
  if (rv.length > 1 && !full) med.add(_pick(rv[1], allVocab, r));
  if (rv.length > 7 && !full) hard.add(_recallWord(rv[2], allVocab)); // one older word from memory

  final out = <Exercise>[];
  var m = 0;
  for (var i = 0; i < intro.length; i++) {
    out.add(intro[i]);
    if (i.isOdd && m < med.length) out.add(med[m++]);
  }
  out
    ..addAll(med.skip(m))
    ..addAll(hard);
  if (out.isEmpty && allVocab.isNotEmpty) out.add(_pick(allVocab.first, allVocab, r));
  return _spread(out);
}

const _hardTypes = {ExType.type, ExType.listenType, ExType.tapHear, ExType.speak, ExType.listenPick};

bool _ordered(List<Exercise> l) {
  for (var i = 2; i < l.length; i++) {
    if (l[i].type == l[i - 1].type && l[i].type == l[i - 2].type) return false;
  }
  final lastIntro = l.lastIndexWhere((e) => e.intro);
  return !l.take(lastIntro + 1).any((e) => _hardTypes.contains(e.type));
}

/// Breaks up runs of three identical types by moving the offender later (never before an intro).
List<Exercise> _spread(List<Exercise> l) {
  for (var i = 2; i < l.length; i++) {
    if (l[i].type != l[i - 1].type || l[i].type != l[i - 2].type) continue;
    final e = l.removeAt(i);
    var placed = false;
    for (var k = i + 1; k <= l.length && !placed; k++) {
      l.insert(k, e);
      if (_ordered(l)) {
        placed = true;
      } else {
        l.removeAt(k);
      }
    }
    if (!placed) l.insert(i, e); // shortcut: unfixable runs (tiny lessons) stay, nothing better to do
  }
  return l;
}

// Emoji that look alike must not share a question.
const _alike = [
  ['☀', '🌤', '🌞', '🌅', '🌙', '🌃', '⭐', '🌧', '🌬', '❄', '⛄', '🕛', ':tarde'],
  ['👨', '👩', '👦', '👧', '🧔', '🎩', '👵', '👴', '👶', '🤵', '👰', '🙋', '👫', '🧑‍🤝‍🧑', '👨‍👩‍👧', '👨‍👦', '👩‍👦', '👥', '🧒', '🧑', '🧍', '👨‍🏫', '🧑‍🏫', '👷', '👨‍🔧', '👨‍🍳', '🧑‍💼', '👨‍💼', '👩‍💼', '👨‍⚕', '🧑‍🎓', '🧑‍💻', '🕵', '🚶', '🏃', '🏊', '🧗', '🤷', '🙅', ':alto', ':baixo', ':fila', ':tio', ':tia', ':primo', ':cabeca', ':cabelo', ':garganta'],
  ['🙂', '😊', '😎', '😢', '😠', '😰', '😨', '😴', '🥱', '😖', '🥶', '🥵', '🤧', '🤒', '🧐', '🥺', '😋', '🤗', '😄', '😫', '😍', '😡', '🤔', '😒', '🤤', '😛', '😇', '😌', '🤣', '😳', '😤', '😱', '🤩', '😞', '😲', '🤨', '🥳', '😵', '😮', '😟', '😷', '🗣'],
  ['👋', '✋', '🤲', '🙏', '🤝', '👍', '👎', '💪', '🦵', '🦶', '👉', '👇', '☝', '🤏', '🤞'],
  ['🥐', '🍞', '🥪', '🧈', '🧀', '🍰', '🍦', '🍬', '🍮', ':torrada', ':nata', ':presunto', ':bolorei', ':francesinha'],
  ['🥛', '☕', '💧', '🧃', '🥤', '🍷', '🥂', '🍺', ':bica', ':galao', ':aguagas', ':vinhobranco', ':vinhoporto', ':azeite', ':xarope'],
  ['📅', '📆', '🗓', '⏰', '🕐', '⏱', '⏳', ':hoje', ':ontem', ':amanha', ':semana', ':semanapassada', ':semanaproxima'],
  ['🔴', '🔵', '🟢', '🟡', '⚫'],
  ['1️⃣', '2️⃣', '3️⃣', '4️⃣', '5️⃣', '6️⃣', '7️⃣', '8️⃣', '9️⃣', '🔟', '🔢', ':senha'],
  ['💶', '🪙', '💳', '🧾', '🏷', '🎫', '🎟', ':euro', ':centimo', ':carteira', ':desconto'],
  ['🚌', '🚆', '🚇', '🚕', '🚏', '🚉', '🚃', '🚦', '🚑', '🚗', '🚚', ':eletrico'],
  ['⬅', '➡', '⬆', '↪', '✅', '❌', '❓', '🔍', '☑', '🔄', '🔁'],
  ['📄', '📋', '📝', '📕', '📓', '📖', '📚', '✉', '📦', '✍', '✏', '📜', '📰', '💌', ':passaporte', ':cartao', ':selo', ':reciboverde'],
  ['🏨', '🏦', '🏠', '🏢', '🏫', '🏥', '🏛', '🏰', '🏪', '🏟', '🏙', '🏧', '🏤', '🏘', '🏡', '🏭', ':torre', ':mosteiro', ':farmacia', ':rua'],
  ['🌼', '🌷', '🌳', '🌲', '🍂', '🌶', '🍀', '🌱', ':manjerico'],
  ['🍎', '🍊', '🍌', '🍅', '🥔', '🍛', '🥣', '🥗', '🍽', '🍚', '🥩', '🐟', '🍲', '🌰', '🧅', ':bacalhau', ':sardinha'],
  ['📞', '📱', '💻', '🖥', '🔌', '🔋', '🌐', '🔑', '🔐', '☎'],
  ['🐱', '🐶', '🐦', '🐰', '🐴', '🐓', '🐺', '🐬', '🐇', '🐢', '🐜', '🦥', '🐔', '🦆', '🐄', '🐖', '🐑', ':cegonha'],
  ['🏖', '🌊', '⛱', '🏞', '⛰', '🌉', ':algarve', ':acores', ':madeira', ':lisboa', ':porto', ':areia'],
  ['💬', '📤', '📧', '📨'],
];

String _bare(String e) => e.replaceAll('\uFE0F', '');

/// Compares the main part of two pictures; the small one in the corner is not enough to tell them apart.
bool _lookAlike(String a, String b) {
  a = _bare(a.split('+').first);
  b = _bare(b.split('+').first);
  if (a == b) return true;
  return _alike.any((g) => g.any((x) => _bare(x) == a) && g.any((x) => _bare(x) == b));
}

String _en(Vocab v) => v.en.first;

Exercise _pick(Vocab v, List<Vocab> pool, Random r, {bool text = false, bool intro = false}) {
  if (!text && v.emoji != null) {
    final d = <Vocab>[];
    for (final x in ([...pool]..shuffle(r))) {
      if (x.emoji == null || x.pt == v.pt || normalize(_en(x)) == normalize(_en(v))) continue;
      if (_lookAlike(x.emoji!, v.emoji!) || d.any((y) => _lookAlike(y.emoji!, x.emoji!))) continue;
      d.add(x);
      if (d.length == 3) break;
    }
    if (d.length >= 2) {
      final all = [v, ...d]..shuffle(r);
      return Exercise(
          type: ExType.pick,
          prompt: 'Which one is “${v.pt}”?',
          key: v.pt,
          speak: v.pt,
          options: [for (final x in all) x.emoji!],
          labels: [for (final x in all) _en(x)],
          emojiOptions: true,
          intro: intro,
          answers: [v.emoji!],
          display: '${inlinePicture(v.emoji)}${_en(v)}');
    }
  }
  final d = _enDistractors(v, pool, r, 3);
  return Exercise(
      type: ExType.pick,
      prompt: 'What does “${v.pt}” mean?',
      key: v.pt,
      speak: v.pt,
      options: ([_en(v), ...d]..shuffle(r)),
      intro: intro,
      answers: v.en,
      display: _en(v));
}

List<String> _enDistractors(Vocab v, List<Vocab> pool, Random r, int n) {
  final bad = v.en.map(normalize).toSet();
  final d = <String>[];
  for (final x in ([...pool]..shuffle(r))) {
    if (x.en.any((e) => bad.contains(normalize(e)))) continue;
    if (d.map(normalize).contains(normalize(_en(x)))) continue;
    d.add(_en(x));
    if (d.length == n) break;
  }
  return d;
}

Exercise _listenPick(Vocab v, List<Vocab> pool, Random r) {
  final d = <String>[];
  for (final x in ([...pool]..shuffle(r))) {
    if (x.pt != v.pt && !d.contains(x.pt)) d.add(x.pt);
    if (d.length == 3) break;
  }
  return Exercise(
      type: ExType.listenPick,
      prompt: 'Tap what you hear',
      key: v.pt,
      speak: v.pt,
      options: ([v.pt, ...d]..shuffle(r)),
      answers: [v.pt],
      display: v.pt);
}

Exercise _match(List<Vocab> src, Random r) {
  final used = <String>{};
  final pairs = <(String, String)>[];
  for (final x in src) {
    if (used.add(normalize(_en(x))) && !pairs.any((p) => p.$1 == x.pt)) pairs.add((x.pt, _en(x)));
    if (pairs.length == 5) break;
  }
  return Exercise(
      type: ExType.match,
      prompt: 'Tap the matching pairs',
      key: pairs.first.$1,
      pairs: pairs,
      answers: const ['ok'],
      display: pairs.map((p) => '${p.$1} = ${p.$2}').join(', '));
}

/// Single words that must not come back as spare tiles: known words, or their English meanings.
Set<String> _knownTiles({bool english = false}) {
  final k = _known();
  if (k.isEmpty) return const {};
  if (!english) return {for (final w in k) normalize(w)};
  return {for (final l in allLessons) for (final v in l.vocab) if (k.contains(v.pt)) for (final m in v.en) normalize(m)};
}

Exercise _bank(Sentence s, List<Sentence> pool, bool ptToEn, Random r) {
  final from = ptToEn ? s.pt.first : s.en.first;
  final to = ptToEn ? s.en : s.pt;
  final ans = tokens(to.first);
  final have = ans.map((t) => normalize(t)).toSet();
  final words = <String>{};
  final skip = _knownTiles(english: ptToEn);
  for (final p in pool) {
    for (final t in tokens(ptToEn ? p.en.first : p.pt.first)) {
      if (!have.contains(normalize(t)) && !skip.contains(normalize(t))) words.add(t.toLowerCase());
    }
  }
  final extra = (words.toList()..shuffle(r)).take(3).toList();
  return Exercise(
      type: ExType.bank,
      prompt: ptToEn ? 'Translate this sentence' : 'Write this in Portuguese',
      key: s.pt.first,
      sentence: from,
      speak: ptToEn ? s.pt.first : null,
      options: ([...ans, ...extra]..shuffle(r)),
      answers: to,
      display: to.first);
}

Exercise _listenType(Sentence s) => Exercise(
    type: ExType.listenType,
    prompt: 'Type what you hear',
    key: s.pt.first,
    speak: s.pt.first,
    answers: s.pt,
    display: s.pt.first);

Exercise _type(Sentence s) => Exercise(
    type: ExType.type,
    prompt: 'Write this in Portuguese',
    key: s.pt.first,
    sentence: s.en.first,
    answers: s.pt,
    display: s.pt.first);

Exercise _blank(Sentence s, List<Sentence> pool, Random r, {String? word}) {
  final raw = s.pt.first.split(RegExp(r'\s+'));
  var idx = word == null ? -1 : raw.indexWhere((w) => normalize(w) == normalize(word));
  final skip = {for (final w in _known()) normalize(coreWord(w))};
  if (idx < 0) idx = raw.indexWhere((w) => w.replaceAll(_edge, '').length >= 3 && !skip.contains(normalize(w)));
  if (idx < 0) idx = raw.indexWhere((w) => w.replaceAll(_edge, '').length >= 3);
  if (idx < 0) idx = 0;
  final w = raw[idx];
  final core = w.replaceAll(_edge, '');
  final shown = [...raw]..[idx] = w.replaceFirst(core, '_____');
  final d = <String>{};
  final spare = _knownTiles();
  for (final p in ([...pool]..shuffle(r))) {
    for (final t in tokens(p.pt.first)) {
      if (t.length >= 3 && normalize(t) != normalize(core) && !spare.contains(normalize(t))) d.add(t.toLowerCase());
    }
    if (d.length >= 6) break;
  }
  return Exercise(
      type: ExType.blank,
      prompt: 'Fill in the missing word',
      key: s.pt.first,
      sentence: shown.join(' '),
      gloss: s.en.first,
      speak: s.pt.first,
      options: ([core.toLowerCase(), ...(d.toList()..shuffle(r)).take(3)]..shuffle(r)),
      answers: [core],
      display: s.pt.first);
}

/// What the finished lessons still have to practise: words and sentences without anything marked as known.
class LeftToLearn {
  final Set<String> words, sentences;
  const LeftToLearn(this.words, this.sentences);

  /// Mistakes that can really be asked again.
  List<String> mistakes(List<String> all) => [for (final m in all) if (words.contains(m) || sentences.contains(m)) m];
}

LeftToLearn? _left;
Object? _leftAt;
LeftToLearn leftToLearn() {
  final at = (app, app.courseState);
  if (_left == null || _leftAt != at) {
    _leftAt = at;
    _left = LeftToLearn(app.deck.keys.toSet(), {for (final s in _worth([for (final l in allLessons) if (app.isDone(l.id)) ...l.sentences])) s.pt.first});
  }
  return _left!;
}

/// Practice session from item keys (mistakes) or random completed items.
List<Exercise> generatePractice(List<String> keys, List<Vocab> pv, List<Sentence> ps, [Random? rng]) {
  final r = rng ?? Random();
  pv = _unknown(pv);
  ps = _worth(ps);
  if (pv.isEmpty && ps.isEmpty) return const [];
  final v = <Vocab>[], s = <Sentence>[];
  for (final k in keys) {
    final a = pv.where((x) => x.pt == k);
    final b = ps.where((x) => x.pt.first == k);
    if (a.isNotEmpty) v.add(a.first);
    if (b.isNotEmpty) s.add(b.first);
  }
  final fill = [...pv]..shuffle(r);
  final fs = [...ps]..shuffle(r);
  final vv = [...v, ...fill.where((x) => !v.contains(x))].take(5).toList();
  final ss = [...s, ...fs.where((x) => !s.contains(x))].take(4).toList();
  // wrong choices need more words than there may be left to practise
  return generate(newVocab: vv, sentences: ss, review: fill.take(5).toList(), allVocab: _choices(pv), allSentences: ps, rng: r);
}

// ---------- new exercise types ----------

/// Everything the caller needs to hide when the user turned listening/speaking off.
List<Exercise> applyPrefs(List<Exercise> all, {required bool listening, required bool speaking}) {
  final l = [
    for (final e in all)
      if ((listening || (e.type != ExType.listenPick && e.type != ExType.listenType && e.type != ExType.tapHear)) &&
          (speaking || e.type != ExType.speak))
        e
  ];
  return l.isEmpty ? all : l;
}

Exercise _tapHear(Sentence s, List<Sentence> pool, Random r) {
  final b = _bank(s, pool, false, r);
  return Exercise(
      type: ExType.tapHear,
      prompt: 'Tap what you hear',
      key: s.pt.first,
      speak: s.pt.first,
      options: b.options,
      answers: s.pt,
      display: s.pt.first);
}

Exercise _speak(Sentence s) => Exercise(
    type: ExType.speak,
    prompt: 'Say this sentence',
    key: s.pt.first,
    sentence: s.pt.first,
    gloss: s.en.first,
    speak: s.pt.first,
    answers: s.pt,
    display: s.pt.first);

// (line, English, reply, English)
const _chats = [
  ('Como te chamas?', 'What is your name?', 'Chamo-me Ana.', 'My name is Ana.'),
  ('Obrigado!', 'Thank you!', 'De nada.', "You're welcome."),
  ('Como estás?', 'How are you?', 'Estou bem, obrigado.', "I'm well, thanks."),
  ('Queres um café?', 'Do you want a coffee?', 'Sim, por favor.', 'Yes, please.'),
  ('Falas inglês?', 'Do you speak English?', 'Falo um pouco.', 'I speak a little.'),
  ('De onde és?', 'Where are you from?', 'Sou de Lisboa.', 'I am from Lisbon.'),
  ('Quanto custa?', 'How much is it?', 'Custa cinco euros.', 'It costs five euros.'),
  ('Desculpe!', 'Sorry!', 'Não faz mal.', "It doesn't matter."),
  ('Que horas são?', 'What time is it?', 'São três horas.', "It's three o'clock."),
  ('Onde fica a estação?', 'Where is the station?', 'Fica ali, à direita.', "It's over there, on the right."),
];

Exercise? _chat(Random r) {
  final known = _usesKnown();
  final open = [for (final c in _chats) if (!known(c.$1) && !known(c.$3)) c];
  if (open.isEmpty) return null;
  final c = open[r.nextInt(open.length)];
  final others = [for (final x in _chats) if (x.$3 != c.$3 && !known(x.$3)) x.$3]..shuffle(r);
  return Exercise(
      type: ExType.chat,
      prompt: 'Complete the chat',
      key: c.$1,
      sentence: c.$1,
      gloss: c.$2,
      speak: c.$1,
      options: [c.$3, ...others.take(2)]..shuffle(r),
      answers: [c.$3],
      display: c.$3);
}

/// Builds exercises following [plan] (type tokens), cycling through the given items.
List<Exercise> _mix(List<String> plan, List<Vocab> uv, List<Sentence> us, List<Vocab> allV, List<Sentence> allS, Random r) {
  final v = _unknown(uv)..shuffle(r), s = _worth(us)..shuffle(r);
  if (v.isEmpty && s.isEmpty) return [];
  allV = _choices(allV);
  var vi = 0, si = 0;
  Vocab nv() => v[vi++ % v.length];
  Sentence ns() => s[si++ % s.length];
  final out = <Exercise>[];
  for (final t in plan) {
    final needsSent = !const {'pick', 'pickT', 'lPick', 'match', 'chat'}.contains(t);
    if ((needsSent && s.isEmpty) || (!needsSent && t != 'chat' && v.isEmpty)) {
      if (v.isNotEmpty) out.add(_pick(nv(), allV, r, text: true));
      continue;
    }
    switch (t) {
      case 'pick':
        out.add(_pick(nv(), allV, r));
      case 'pickT':
        out.add(_pick(nv(), allV, r, text: true));
      case 'lPick':
        out.add(_listenPick(nv(), allV, r));
      case 'match':
        out.add(v.length >= 3 ? _match(v, r) : _pick(nv(), allV, r));
      case 'bank':
        out.add(_bank(ns(), allS, true, r));
      case 'bankEn':
        out.add(_bank(ns(), allS, false, r));
      case 'lType':
        out.add(_listenType(ns()));
      case 'blank':
        out.add(_blank(ns(), allS, r));
      case 'type':
        out.add(_type(ns()));
      case 'tapHear':
        out.add(_tapHear(ns(), allS, r));
      case 'chat':
        out.addAll([?_chat(r)]);
    }
  }
  return out;
}

const _reviewPlan = ['pick', 'bank', 'lType', 'blank', 'match', 'lPick', 'bankEn', 'type', 'tapHear', 'chat', 'pickT', 'blank', 'bank', 'lType', 'type'];
const _hardPlan = ['type', 'lType', 'bankEn', 'blank', 'tapHear', 'type', 'lType', 'bankEn', 'blank', 'type', 'tapHear', 'bank', 'lType', 'type', 'blank'];

(List<Vocab>, List<Sentence>) _poolUpToUnit(int u) {
  final ls = [for (final x in units.take(u + 1)) ...x.lessons];
  return ([for (final l in ls) ...l.vocab], [for (final l in ls) ...l.sentences]);
}

/// 15-exercise review of one unit (checkpoint); [hard] = legendary version.
List<Exercise> generateUnitReview(int unitIndex, [Random? rng, bool hard = false]) {
  final r = rng ?? Random();
  final (allV, allS) = _poolUpToUnit(unitIndex);
  final ls = units[unitIndex].lessons;
  return _mix(hard ? _hardPlan : _reviewPlan, [for (final l in ls) ...l.vocab], [for (final l in ls) ...l.sentences], allV, allS, r);
}

/// 15-exercise placement test covering everything before [unitIndex].
List<Exercise> generateJumpTest(int unitIndex, [Random? rng]) {
  final r = rng ?? Random();
  final before = unitIndex <= 0 ? 1 : unitIndex;
  final (allV, allS) = _poolUpToUnit(before - 1);
  return _mix(_hardPlan, allV, allS, allV, allS, r);
}

(List<Vocab>, List<Sentence>) _learnedPool() {
  var ls = [for (final l in allLessons) if (app.completed.contains(l.id)) l];
  if (ls.isEmpty) ls = units.first.lessons;
  return ([for (final l in ls) ...l.vocab], [for (final l in ls) ...l.sentences]);
}

List<Exercise> generateListeningPractice([Random? rng]) {
  final (v, s) = _learnedPool();
  return listeningFrom(v, s, rng);
}

List<Exercise> listeningFrom(List<Vocab> v, List<Sentence> s, [Random? rng]) => _mix(
    ['lPick', 'lType', 'tapHear', 'lPick', 'lType', 'tapHear', 'lPick', 'lType', 'tapHear', 'lPick'], v, s, v, s, rng ?? Random());

List<Exercise> generateSpeakingPractice([Random? rng]) {
  final (_, s) = _learnedPool();
  return speakingFrom(s, rng);
}

List<Exercise> speakingFrom(List<Sentence> s, [Random? rng]) {
  final r = rng ?? Random();
  final l = _worth(s)..shuffle(r);
  return [for (var i = 0; i < 8 && l.isNotEmpty; i++) _speak(l[i % l.length])];
}

// ---------- daily review ----------

/// English to Portuguese from memory. Other course words with the same meaning are accepted too.
Exercise _recallWord(Vocab v, List<Vocab> pool) {
  final en = normalize(_en(v));
  return Exercise(
      type: ExType.type,
      prompt: 'Write this in Portuguese',
      key: v.pt,
      sentence: '${inlinePicture(v.emoji)}${_en(v)}',
      answers: {v.pt, coreWord(v.pt), for (final x in pool) if (normalize(_en(x)) == en) x.pt}.toList(),
      display: v.pt);
}

/// One exercise per word, mixed across topics. The stronger the memory, the harder the recall:
/// recognise it, then hear or place it, then produce it from English.
List<Exercise> generateReview(List<Vocab> words, List<Vocab> pool, List<Sentence> sentences,
    {required double Function(Vocab) stability, bool listening = true, Random? rng}) {
  final r = rng ?? Random();
  pool = _choices(pool);
  sentences = _worth(sentences);
  final said = [for (final s in sentences) ' ${normalize(s.pt.first)} '];
  final out = <Exercise>[];
  for (final v in [...words]..shuffle(r)) {
    final days = stability(v), core = coreWord(v.pt);
    final find = ' ${normalize(core)} ';
    final uses = core.contains(RegExp(r'[ -]')) ? const <Sentence>[] : [for (var i = 0; i < said.length; i++) if (said[i].contains(find)) sentences[i]];
    Exercise inSentence() => _blank(uses[r.nextInt(uses.length)], sentences, r, word: core);
    out.add(switch (days) {
      < 1.5 => r.nextBool() || !listening ? _pick(v, pool, r) : _listenPick(v, pool, r),
      < 10 => uses.isNotEmpty && r.nextBool() ? _tagged(inSentence(), v.pt) : listening && r.nextBool() ? _spell(v) : _recallWord(v, pool),
      _ => _recallWord(v, pool),
    });
  }
  return _spread(out);
}

/// The same exercise, counted for one word instead of the whole sentence.
Exercise _tagged(Exercise e, String word) => Exercise(
    type: e.type, prompt: e.prompt, key: e.key, sentence: e.sentence, gloss: e.gloss, speak: e.speak, options: e.options, answers: e.answers, display: e.display, word: word);

// ---------- Ouvir e Escrever (listening & typing section) ----------

enum LTMode { dictation, spelling, comprehension, writing, mixed }

/// Prompt of typing exercises whose answer is English (no accent keys, English hint).

Exercise _typeEn(Sentence s) => Exercise(
    type: ExType.type, prompt: typeEnPrompt, key: s.pt.first, sentence: s.pt.first, answers: s.en, display: s.en.first);

Exercise _spell(Vocab v) => Exercise(
    type: ExType.listenType, prompt: 'Type the word you hear', key: v.pt, speak: v.pt, answers: [v.pt], display: v.pt);

/// Lessons of a CEFR level (empty when the level has no units yet).
List<Lesson> lessonsOfLevel(String level) {
  final sec = cefrSections.where((s) => s.$1 == level);
  if (sec.isEmpty) return [];
  final (_, a, b) = sec.first;
  return [for (var i = a; i < b && i < units.length; i++) ...units[i].lessons];
}

/// Which listening and writing sessions still have something to ask at [level].
Set<LTMode> listenTypeModesLeft(String level) {
  final ls = lessonsOfLevel(level);
  if (_unknown([for (final l in ls) ...l.vocab]).isEmpty) return const {};
  final sentences = _worth([for (final l in ls) ...l.sentences]).isNotEmpty;
  return {for (final m in LTMode.values) if (sentences || (m != LTMode.dictation && m != LTMode.writing)) m};
}

/// ~12 exercises for [mode] drawn from the lessons of CEFR [level].
List<Exercise> generateListenTypeSession(LTMode mode, String level, [Random? rng]) {
  final r = rng ?? Random();
  final ls = lessonsOfLevel(level);
  final v = <Vocab>[], s = <Sentence>[];
  for (final x in ls) {
    for (final w in x.vocab) {
      if (!v.any((y) => y.pt == w.pt)) v.add(w);
    }
    for (final t in x.sentences) {
      if (!s.any((y) => y.pt.first == t.pt.first)) s.add(t);
    }
  }
  final unknown = _unknown(v), worth = _worth(s);
  v
    ..clear()
    ..addAll(unknown)
    ..shuffle(r);
  s
    ..clear()
    ..addAll(worth)
    ..shuffle(r);
  const n = 12;
  switch (mode) {
    case LTMode.dictation:
      return [for (final t in s.take(n)) _listenType(t)];
    case LTMode.spelling:
      return [for (final w in v.take(n)) _spell(w)];
    case LTMode.comprehension:
      return _mix(['tapHear', 'lPick', 'bank', 'tapHear', 'lPick', 'bank', 'tapHear', 'lPick', 'bank', 'tapHear', 'lPick', 'bank'], v, s, v, s, r);
    case LTMode.writing:
      return [for (var i = 0; i < s.length && i < n; i++) i.isEven ? _type(s[i]) : _typeEn(s[i])];
    case LTMode.mixed:
      final out = _mix(['lType', 'type', 'tapHear', 'lPick', 'lType', 'bankEn', 'lType', 'type', 'tapHear', 'lPick'], v, s, v, s, r);
      if (v.isNotEmpty) out.insertAll(out.length ~/ 2, [_spell(v[0]), if (v.length > 1) _spell(v[1])]);
      return out;
  }
}
