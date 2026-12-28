import 'verb_forms.dart';

/// The tenses heard most in everyday Portuguese, in the order they are worth learning.
enum Tense {
  present('Presente', 'I speak', 'What is true now, or what you do regularly.', 'Falo português todos os dias.', 'I speak Portuguese every day.'),
  now('Estar a + infinitivo', 'I am speaking', 'What is happening right now. Use "estou, estás, está, estamos, estão" + "a" + the verb.', 'Estou a falar com a Ana.', 'I am speaking with Ana.'),
  past('Pretérito perfeito', 'I spoke', 'Something finished: yesterday, last week, once. It also covers "I have spoken".', 'Ontem falei com a Ana.', 'Yesterday I spoke with Ana.'),
  imperfect('Pretérito imperfeito', 'I used to speak', 'Habits and scenes in the past. "Queria" and "podia" also make requests polite.', 'Antes falava muito com ela.', 'I used to speak with her a lot.'),
  future('Ir + infinitivo', 'I am going to speak', 'Plans and the future. Use "vou, vais, vai, vamos, vão" + the verb.', 'Amanhã vou falar com a Ana.', 'Tomorrow I am going to speak with Ana.'),
  command('Imperativo', 'Speak!', 'Asking or telling someone to do something. The "tu" form is for friends and family, the second one for people you address formally.', 'Fala mais devagar, por favor.', 'Speak more slowly, please.'),
  subjunctive('Presente do conjuntivo', '(hope) that I speak', 'After wishes, needs and doubts: "espero que", "quero que", "é preciso que", "talvez".', 'Espero que ele fale comigo.', 'I hope that he speaks with me.');

  final String name, en, use, example, exampleEn;
  const Tense(this.name, this.en, this.use, this.example, this.exampleEn);
}

const persons = ['eu', 'tu', 'ele / ela', 'nós', 'eles / elas'];
const personsEn = ['I', 'you', 'he / she', 'we', 'they'];
const _estar = ['estou', 'estás', 'está', 'estamos', 'estão'], _ir = ['vou', 'vais', 'vai', 'vamos', 'vão'];

class Verb {
  final String pt;

  /// English: base, he/she form, past, -ing form.
  final String en, en3, enPast, enIng;

  /// The rest of an example sentence, Portuguese and English.
  final String rest, restEn;

  /// Verbs of being, having and knowing sound odd in some tenses, so the drill leaves those out.
  final bool action;
  const Verb(this.pt, this.en, this.en3, this.enPast, this.enIng, this.rest, this.restEn, {this.action = true});

  List<String> _row(int i) => verbForms[pt]!.split('|')[i].split(' ');

  /// Forms for eu, tu, ele, nós, eles; for commands: tu, formal. Empty when the verb has no such form.
  List<String> forms(Tense t) => switch (t) {
        Tense.present => _row(0),
        Tense.now => [for (final e in _estar) '$e a $pt'],
        Tense.past => _row(1),
        Tense.imperfect => _row(2),
        Tense.future => [for (final v in _ir) '$v $pt'],
        Tense.subjunctive => _row(3),
        Tense.command => _row(4).first == '?' ? const [] : [_row(4).first, _row(3)[2]],
      };
}

/// The most used verbs first.
const verbs = [
  Verb('ser', 'be', 'is', 'was', 'being', 'de Lisboa', 'from Lisbon', action: false),
  Verb('estar', 'be', 'is', 'was', 'being', 'em casa', 'at home', action: false),
  Verb('ter', 'have', 'has', 'had', 'having', 'tempo', 'time', action: false),
  Verb('ir', 'go', 'goes', 'went', 'going', 'ao supermercado', 'to the supermarket'),
  Verb('fazer', 'make', 'makes', 'made', 'making', 'o jantar', 'dinner'),
  Verb('querer', 'want', 'wants', 'wanted', 'wanting', 'um café', 'a coffee', action: false),
  Verb('poder', 'be able to', 'can', 'could', 'being able to', 'ajudar', 'help', action: false),
  Verb('saber', 'know', 'knows', 'knew', 'knowing', 'a resposta', 'the answer', action: false),
  Verb('dizer', 'tell', 'tells', 'told', 'telling', 'a verdade', 'the truth'),
  Verb('ver', 'watch', 'watches', 'watched', 'watching', 'um filme', 'a film'),
  Verb('vir', 'come', 'comes', 'came', 'coming', 'de autocarro', 'by bus'),
  Verb('dar', 'give', 'gives', 'gave', 'giving', 'um presente à Ana', 'Ana a present'),
  Verb('ficar', 'stay', 'stays', 'stayed', 'staying', 'em casa', 'at home'),
  Verb('falar', 'speak', 'speaks', 'spoke', 'speaking', 'com a Ana', 'with Ana'),
  Verb('gostar', 'like', 'likes', 'liked', 'liking', 'de música', 'music', action: false),
  Verb('precisar', 'need', 'needs', 'needed', 'needing', 'de ajuda', 'help', action: false),
  Verb('esperar', 'wait', 'waits', 'waited', 'waiting', 'pelo autocarro', 'for the bus'),
  Verb('comer', 'eat', 'eats', 'ate', 'eating', 'sopa', 'soup'),
  Verb('beber', 'drink', 'drinks', 'drank', 'drinking', 'água', 'water'),
  Verb('dormir', 'sleep', 'sleeps', 'slept', 'sleeping', 'bem', 'well'),
  Verb('sair', 'leave', 'leaves', 'left', 'leaving', 'cedo', 'early'),
  Verb('chegar', 'arrive', 'arrives', 'arrived', 'arriving', 'tarde', 'late'),
  Verb('trabalhar', 'work', 'works', 'worked', 'working', 'em casa', 'at home'),
  Verb('comprar', 'buy', 'buys', 'bought', 'buying', 'pão', 'bread'),
  Verb('pagar', 'pay', 'pays', 'paid', 'paying', 'a conta', 'the bill'),
  Verb('ligar', 'call', 'calls', 'called', 'calling', 'à minha mãe', 'my mother'),
  Verb('ouvir', 'listen', 'listens', 'listened', 'listening', 'música', 'to music'),
  Verb('perceber', 'understand', 'understands', 'understood', 'understanding', 'a pergunta', 'the question', action: false),
  Verb('conhecer', 'know', 'knows', 'met', 'getting to know', 'o Rui', 'Rui', action: false),
  Verb('levar', 'take', 'takes', 'took', 'taking', 'o guarda-chuva', 'the umbrella'),
  Verb('trazer', 'bring', 'brings', 'brought', 'bringing', 'o pão', 'the bread'),
  Verb('pôr', 'set', 'sets', 'set', 'setting', 'a mesa', 'the table'),
  Verb('abrir', 'open', 'opens', 'opened', 'opening', 'a janela', 'the window'),
  Verb('fechar', 'close', 'closes', 'closed', 'closing', 'a porta', 'the door'),
  Verb('ler', 'read', 'reads', 'read', 'reading', 'o jornal', 'the newspaper'),
  Verb('escrever', 'write', 'writes', 'wrote', 'writing', 'uma mensagem', 'a message'),
  Verb('ajudar', 'help', 'helps', 'helped', 'helping', 'a Rita', 'Rita'),
  Verb('jogar', 'play', 'plays', 'played', 'playing', 'futebol', 'football'),
  Verb('tomar', 'have', 'has', 'had', 'having', 'o pequeno-almoço', 'breakfast'),
];
