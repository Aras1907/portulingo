import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/data/dictionary.dart';
import 'package:portulingo/data/sounds.dart';
import 'package:portulingo/data/stories.dart';
import 'package:portulingo/logic/generator.dart';

Iterable<String> _courseText() sync* {
  for (final l in allLessons) {
    for (final v in l.vocab) {
      yield v.pt;
    }
    for (final s in l.sentences) {
      yield* s.pt;
    }
  }
}

void main() {
  test('size', () {
    expect(units.length, greaterThanOrEqualTo(16));
    expect(allLessons.length, greaterThanOrEqualTo(70));
    expect(stories.length, greaterThanOrEqualTo(16));
    expect(soundTips.length, greaterThanOrEqualTo(25));
  });

  test('lesson ids unique, minimum content, units have tips', () {
    final ids = allLessons.map((l) => l.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final l in allLessons) {
      expect(l.vocab.length, greaterThanOrEqualTo(5), reason: l.id);
      expect(l.sentences.length, greaterThanOrEqualTo(4), reason: l.id);
      for (final s in l.sentences) {
        expect(s.pt, isNotEmpty);
        expect(s.en, isNotEmpty);
      }
    }
    for (final u in units) {
      expect(u.tips.length, greaterThan(250), reason: u.title);
      expect(u.lessons.length, greaterThanOrEqualTo(4), reason: u.title);
    }
    final colors = units.map((u) => u.color.toARGB32()).toList();
    expect(colors.toSet().length, colors.length);
  });

  test('the most common everyday words are taught', () {
    final taught = {for (final l in allLessons) for (final v in l.vocab) v.pt};
    const common = [
      'quem', 'o que', 'onde', 'quando', 'porquê', 'quanto', 'aqui', 'ali', 'também', 'só', 'tudo', 'nada', 'alguém', 'ninguém', //
      'grande', 'pequeno', 'bom', 'mau', 'bonito', 'caro', 'barato', 'fácil', 'difícil', 'branco', 'preto', 'vermelho', 'azul', //
      'a casa', 'a porta', 'a janela', 'a mesa', 'a cama', 'o carro', 'o autocarro', 'a rua', 'a pessoa', 'o homem', 'a mulher', 'a criança', //
      'a água', 'o pão', 'o ovo', 'o frango', 'o copo', 'hoje', 'ontem', 'amanhã', 'agora', 'sempre', 'nunca', //
    ];
    expect(common.where((w) => !taught.contains(w)), isEmpty);
  });

  test('no gerund progressive in pt text', () {
    final re = RegExp(r'\b(estou|está|estás|estamos|estão|estava)\s+\w+(ando|endo|indo)\b', caseSensitive: false);
    final all = [..._courseText(), for (final s in stories) for (final l in s.lines) l.pt, for (final u in units) u.tips];
    for (final t in all) {
      final m = re.firstMatch(t);
      // the tips mention the Brazilian form on purpose
      if (m != null && !t.contains('estou comendo')) fail('gerund progressive: $t');
    }
  });

  test('no Brazilian giveaways', () {
    final bad = RegExp(
        r'\b(ônibus|onibus|trem|celular|café da manhã|banheiro|garota|geladeira|tela|suco|bonde|vitrine|cardápio|resfriado|gol|ótimo!? demais)\b',
        caseSensitive: false);
    final lines = [..._courseText(), for (final s in stories) for (final l in s.lines) l.pt];
    for (final t in lines) {
      expect(bad.hasMatch(t), isFalse, reason: t);
    }
    for (final t in lines) {
      expect(RegExp(r'\bvocê está\b', caseSensitive: false).hasMatch(t), isFalse, reason: t);
      expect(RegExp(r'\bme chamo\b|\bme ligue\b', caseSensitive: false).hasMatch(t), isFalse, reason: t);
    }
    for (final u in units) {
      // tips may mention the Brazilian words only to warn against them
      expect(u.tips.contains('legal'), isFalse, reason: u.title);
    }
  });

  test('every token has a dictionary hint', () {
    final missing = <String>{};
    void check(String t) {
      for (final w in tokens(t)) {
        if (hintFor(w) == null) missing.add(w.toLowerCase());
      }
    }
    _courseText().forEach(check);
    for (final s in stories) {
      for (final l in s.lines) {
        check(l.pt);
      }
    }
    expect(missing, isEmpty, reason: missing.toList().join('\n'));
  });

  test('stories are consistent', () {
    const cast = {'galo', 'lurdes', 'tiago', 'ines', 'manuel', 'rita', 'bolacha'};
    final ids = stories.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(stories.first.unlockAfterUnit, -1);
    for (final s in stories) {
      expect(s.unlockAfterUnit, lessThan(units.length), reason: s.id);
      expect(s.lines.length, inInclusiveRange(10, 18), reason: s.id);
      expect(s.questions.length, inInclusiveRange(3, 4), reason: s.id);
      for (final c in s.cast) {
        expect(cast.contains(c), isTrue, reason: '${s.id} $c');
      }
      for (final l in s.lines) {
        expect(l.speaker.isEmpty || cast.contains(l.speaker), isTrue, reason: '${s.id} ${l.speaker}');
        if (l.speaker.isNotEmpty) expect(s.cast.contains(l.speaker), isTrue, reason: '${s.id} ${l.speaker} not in cast');
        expect(l.pt, isNotEmpty);
        expect(l.en, isNotEmpty);
      }
      for (final q in s.questions) {
        expect(q.afterLine, inInclusiveRange(0, s.lines.length - 1), reason: s.id);
        expect(q.correct, inInclusiveRange(0, q.options.length - 1), reason: s.id);
        expect(q.options.length, greaterThanOrEqualTo(2));
      }
    }
  });

  test('sound tips are filled in', () {
    for (final t in soundTips) {
      expect(t.symbol.isNotEmpty && t.title.isNotEmpty && t.example.isNotEmpty && t.exampleEn.isNotEmpty && t.explanation.isNotEmpty, isTrue, reason: t.title);
    }
  });
}
