import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/logic/mistakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Meanings.load);

  Mistake only(String heard, String want) => explainMistakes(heard, [want]).single;

  test('says which word was heard and what it means', () {
    final galo = only('o galo', 'O gato.');
    expect((galo.expected, galo.meaning, galo.heard, galo.heardMeaning), ('gato', 'cat', 'galo', 'rooster'));
    expect(galo.tips.single, contains('“t”'));

    final pau = only('eu quero pau', 'Eu quero pão'); // not a course word
    expect((pau.heard, pau.heardMeaning), ('pau', 'stick / wood'));
    expect(pau.tips.single, contains('nose'));

    expect(only('obrigada', 'Obrigado').tips.single, contains('“oo”'));
  });

  test('nothing to explain when every word was said', () {
    expect(explainMistakes('sou de lisboa', ['Sou de Lisboa.']), isEmpty);
    expect(explainMistakes('tudo de joão\nsou de lisboa', ['Sou de Lisboa.']), isEmpty);
  });

  test('a word that was not heard gets tips but no guess', () {
    final m = only('bom', 'Bom dia');
    expect((m.expected, m.heard), ('dia', null));
    expect(m.tips, isNotEmpty);
  });

  test('a word that passed is mentioned only if one sound makes it another word', () {
    final pato = only('o pato', 'O gato');
    expect((pato.passed, pato.heard), (true, 'pato'));
    expect(pato.heardMeaning, 'duck');
    expect(explainMistakes('rápido', ['do']).where((m) => m.passed), isEmpty);
  });

  test('sounds follow Lisbon pronunciation', () {
    List<String> ids(String w) => [for (final s in soundsOf(w)) s.$2];
    expect(ids('noite'), ['n', 'oi', 't', 'e-end']);
    expect(ids('carro'), ['k', 'á', 'R', 'o-weak']);
    expect(ids('caro'), ['k', 'á', 'r', 'o-weak']);
    expect(ids('casas'), ['k', 'á', 'z', 'a-weak', 's-end']);
    expect(ids('queijo'), ['k', 'ei', 'zh', 'o-weak']);
    expect(ids('amanhã'), ['a-weak', 'm', 'a-weak', 'nh', 'ã']);
    expect(ids('hotel'), ['o-weak', 't', 'e', 'l-end']);
    expect(ids('cama'), ['k', 'a-closed', 'm', 'a-weak']);
    expect(ids('falam'), ['f', 'á', 'l', 'am']);
    expect(ids('também'), ['t', 'nasal', 'b', 'em']);
    expect(ids('coração'), ['k', 'o-weak', 'r', 'a-weak', 's', 'ão']);
    expect(ids('os'), ['o-weak', 's-end']);
    expect(ids('e'), ['i']);
  });

  test('the meanings file is clean', () {
    final lines = File('assets/words.txt').readAsLinesSync();
    expect(lines.length, greaterThan(20000));
    for (final l in lines) {
      final parts = l.split('\t');
      expect(parts.length, 2, reason: l);
      expect(parts[1].trim(), isNotEmpty, reason: l);
      expect(parts[1].length, lessThanOrEqualTo(90), reason: l);
    }
  });
}
