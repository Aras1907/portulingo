import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/data/course.dart';
import 'package:portulingo/data/pictures.dart';
import 'package:portulingo/widgets/picture_art.dart';

void main() {
  final words = {for (final u in units) for (final l in u.lessons) for (final v in l.vocab) (v.pt, v.en.first)};

  test('every picture belongs to a course word and can be drawn', () {
    final used = <String>{};
    for (final MapEntry(key: word, value: picture) in pictures.entries) {
      final [pt, ...en] = word.split('=');
      expect(words.any((w) => w.$1 == pt && (en.isEmpty || w.$2 == en.first)), isTrue, reason: '$word is not in the course');
      final parts = picture.split('+');
      expect(parts.length, lessThanOrEqualTo(2), reason: word);
      for (final p in parts) {
        if (p.startsWith(':')) {
          expect(pictureArt, contains(p.substring(1)), reason: word);
          used.add(p.substring(1));
        } else {
          expect(p, isNotEmpty, reason: word);
          expect(RegExp(r'^[A-Za-z]').hasMatch(p), isFalse, reason: word);
        }
      }
    }
    expect(pictureArt.keys.toSet().difference(used), isEmpty, reason: 'drawings nothing uses');
  });

  test('words with different meanings have different pictures', () {
    // the same thing said twice, or a verb and its noun
    const same = [
      {'bom dia', 'a manhã'}, {'por favor', 'se faz favor'}, {'o avô', 'velho'}, {'estou a comer', 'comi'}, {'estou a estudar', 'vais estudar'}, //
      {'tomar banho', 'tomar duche'}, {'jantar', 'o jantar', 'jantámos'}, {'um', 'a primeira vez'}, {'o sol', 'fazia sol'}, //
      {'a chuva', 'vai chover', 'estava a chover'}, {'a viagem', 'vamos viajar'}, {'o braço', 'o ponto forte'}, {'os olhos', 'vi'}, //
      {'a prenda', 'o presente'}, {'a chamada', 'vou ligar'}, {'concordar', 'estar de acordo'}, {'abri', 'abrir'}, {'disse', 'dizer'}, {'o sonho', 'sonhar com'}, //
      {'vestir-se', 'usar'}, {'esperar=to wait', 'aguardar'}, {'ligar', 'telefonar'}, {'resolver', 'a solução'}, {'duvidar', 'a dúvida'}, //
      {'preocupado', 'preocupar-se'}, {'prometer', 'a promessa'}, {'perguntar', 'a pergunta'}, {'emigrar', 'a emigração'}, //
      {'a batata', 'as batatas'}, {'o sal', 'salgado'}, {'a faca', 'cortar'}, //
    ];
    final by = <String, Set<String>>{};
    pictures.forEach((w, p) => (by[p] ??= {}).add(w));
    for (final group in by.values.where((g) => g.length > 1)) {
      expect(same.any((s) => s.containsAll(group)), isTrue, reason: '$group');
    }
  });
}
