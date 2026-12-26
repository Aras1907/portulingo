import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/logic/checker.dart';
import 'package:portulingo/logic/generator.dart';
import 'package:portulingo/models.dart';

void main() {
  group('checker', () {
    test('ignores case, punctuation, spaces', () {
      expect(checkAnswer('  olá,   BOM dia!! ', ['Olá, bom dia!']), Verdict.correct);
    });
    test('accent-less is accepted with a note', () {
      expect(checkAnswer('o pao', ['o pão']), Verdict.accentsOff);
      expect(checkAnswer('o pão', ['o pão']), Verdict.correct);
    });
    test('contractions are expanded on both sides', () {
      expect(checkAnswer("I am hungry", ["I'm hungry"]), Verdict.correct);
      expect(checkAnswer("I'm hungry", ['I am hungry']), Verdict.correct);
      expect(checkAnswer("I don't know", ['I do not know']), Verdict.correct);
      expect(checkAnswer("It's late", ['it is late']), Verdict.correct);
      expect(checkAnswer("I can't", ['I cannot']), Verdict.correct);
    });
    test('a different ending or short word is a grammar mistake, not a typo', () {
      for (final (said, want) in [
        ('a casaco é preto', 'o casaco é preto'),
        ('o gata bebe', 'o gato bebe'),
        ('eu fala português', 'eu falo português'),
        ('os gato bebem', 'os gatos bebem'),
        ('eles fala muito', 'eles falam muito'),
        ('as gatos', 'as gatas'),
        ('um mesa', 'uma mesa'),
        ('quero este livro', 'quero esse livro'),
      ]) {
        expect(checkAnswer(said, [want]), Verdict.wrong, reason: '$said / $want');
      }
      expect(checkAnswer('o cassaco é preto', ['o casaco é preto']), Verdict.typo);
      expect(checkAnswer('ogato bebe', ['o gato bebe']), Verdict.typo);
      expect(checkAnswer('the red cars', ['the red car'], portuguese: false), Verdict.wrong); // car/cars changes the meaning
      expect(checkAnswer('he eat bread', ['he eats bread'], portuguese: false), Verdict.typo);
    });
    test('one typo is tolerated for answers longer than 4 chars', () {
      expect(checkAnswer('o gato bebe agua', ['o gato bebe água']), Verdict.accentsOff);
      expect(checkAnswer('o gato bebe aguaa', ['o gato bebe água']), Verdict.typo);
      expect(checkAnswer('gato', ['gata']), Verdict.wrong); // too short
      expect(checkAnswer('o gato bebe', ['o cao bebe']), Verdict.wrong);
      expect(checkAnswer('obrigdo', ['obrigado']), Verdict.typo);
      expect(checkAnswer('obrigdo', ['obrigado'], typos: false), Verdict.wrong);
    });
    test('speech match needs 70% word overlap', () {
      expect(speechMatches('eu gosto de café', ['Eu gosto de café.']), isTrue);
      expect(speechMatches('eu gosto de', ['Eu gosto de café quente']), isFalse);
      expect(speechMatches('gosto de café quente eu', ['Eu gosto de café quente']), isTrue);
      expect(speechMatches('', ['olá']), isFalse);
    });
    test('multiple accepted answers and wrong', () {
      expect(checkAnswer("I'm hungry", ["I am hungry", "I'm hungry"]), Verdict.correct);
      expect(checkAnswer('hungry', ['I am hungry']), Verdict.wrong);
      expect(checkAnswer('', ['x']), Verdict.wrong);
    });
  });

  group('course and generator', () {
    test('size', () {
      expect(units.length, greaterThanOrEqualTo(8));
      expect(allLessons.length, greaterThanOrEqualTo(32));
    });
    test('every lesson yields valid exercises', () {
      for (final l in allLessons) {
        for (var seed = 0; seed < 5; seed++) {
          final exs = generateLesson(l, Random(seed));
          expect(exs.length, inInclusiveRange(12, 20), reason: l.id);
          for (final e in exs) {
            expect(e.answers, isNotEmpty);
            if (e.type == ExType.speak) {
              expect(e.sentence, isNotEmpty);
              expect(speechMatches(e.display, e.answers), isTrue);
            } else if (e.type == ExType.chat) {
              expect(e.options.length, 3);
              expect(e.options.toSet().length, 3);
              expect(e.options, contains(e.display));
            } else if (e.type == ExType.match) {
              expect(e.pairs.length, inInclusiveRange(3, 5), reason: l.id);
              expect({for (final p in e.pairs) p.$1}.length, e.pairs.length);
              expect({for (final p in e.pairs) p.$2}.length, e.pairs.length);
            } else if (e.type == ExType.bank || e.type == ExType.tapHear) {
              final tiles = e.options.map(normalize).toList();
              for (final t in tokens(e.display)) {
                expect(tiles.remove(normalize(t)), isTrue, reason: '${l.id} ${e.display}');
              }
              expect(checkAnswer(tokens(e.display).join(' '), e.answers), Verdict.correct);
            } else if (e.type == ExType.pick || e.type == ExType.listenPick || e.type == ExType.blank) {
              expect(e.options.length, greaterThanOrEqualTo(3), reason: l.id);
              expect(e.options.toSet().length, e.options.length, reason: '${l.id} ${e.prompt}');
              expect(e.options.any((o) => checkAnswer(o, e.answers) != Verdict.wrong), isTrue, reason: '${l.id} ${e.prompt}');
            }
          }
        }
      }
    });
    test('lessons include the new types', () {
      final types = {for (final l in allLessons) for (final e in generateLesson(l, Random(1))) e.type};
      expect(types, containsAll([ExType.speak, ExType.tapHear]));
    });
    test('speak and listening exercises are removed when disabled', () {
      final exs = generateLesson(allLessons.first, Random(2));
      expect(exs.any((e) => e.type == ExType.speak), isTrue);
      final off = applyPrefs(exs, listening: false, speaking: false);
      expect(off.any((e) => e.type == ExType.speak), isFalse);
      expect(off.any((e) => e.type == ExType.listenType || e.type == ExType.listenPick || e.type == ExType.tapHear), isFalse);
      expect(off, isNotEmpty);
    });
    test('unit review and jump test are valid for every unit', () {
      void valid(List<Exercise> exs, String why) {
        expect(exs.length, 15, reason: why);
        for (final e in exs) {
          expect(e.answers, isNotEmpty, reason: why);
          if (e.type == ExType.match) expect(e.pairs.length, greaterThanOrEqualTo(3), reason: why);
          if (e.type == ExType.bank || e.type == ExType.tapHear) {
            final tiles = e.options.map(normalize).toList();
            for (final t in tokens(e.display)) {
              expect(tiles.remove(normalize(t)), isTrue, reason: '$why ${e.display}');
            }
          }
          if (e.type == ExType.pick || e.type == ExType.listenPick || e.type == ExType.blank) {
            expect(e.options.toSet().length, e.options.length, reason: why);
            expect(e.options.any((o) => checkAnswer(o, e.answers, typos: false) != Verdict.wrong), isTrue, reason: why);
          }
        }
      }

      for (var u = 0; u < units.length; u++) {
        for (var seed = 0; seed < 3; seed++) {
          valid(generateUnitReview(u, Random(seed)), 'review $u');
          final hard = generateUnitReview(u, Random(seed), true);
          valid(hard, 'legendary $u');
          expect(hard.any((e) => e.type == ExType.pick || e.type == ExType.listenPick), isFalse);
          valid(generateJumpTest(u, Random(seed)), 'jump $u');
        }
      }
      expect(units.length, 44);
    });
    test('listening and speaking practice', () {
      final v = [for (final l in units.first.lessons) ...l.vocab], s = [for (final l in units.first.lessons) ...l.sentences];
      final lis = listeningFrom(v, s, Random(3));
      expect(lis, isNotEmpty);
      expect(lis.every((e) => const {ExType.listenPick, ExType.listenType, ExType.tapHear}.contains(e.type)), isTrue);
      final sp = speakingFrom(s, Random(3));
      expect(sp.every((e) => e.type == ExType.speak), isTrue);
      expect(sp, isNotEmpty);
    });
    test('pt-PT content has no gerund progressive', () {
      for (final l in allLessons) {
        for (final s in l.sentences) {
          expect(RegExp(r'\best\w+ \w+ando\b').hasMatch(s.pt.first), isFalse);
        }
      }
    });
  });
}
