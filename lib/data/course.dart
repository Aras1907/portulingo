import 'package:flutter/material.dart';
import '../models.dart';
import 'builders.dart';
import 'course_a.dart';
import 'course_b.dart';
import 'course_c.dart';
import 'course_d.dart';
import 'course_e.dart';
import 'course_f.dart';
import 'course_g.dart';
import 'course_h.dart';
import 'course_i.dart';

final List<Unit> _baseUnits = [
  Unit('Primeiras palavras', 'Say hello, be polite, say goodbye',
      '• "Obrigado" is said by men and "obrigada" by women: the word agrees with the speaker, not with the listener.\n\n'
      '• Greetings follow the clock: "bom dia" (until lunch), "boa tarde" (afternoon), "boa noite" (evening and bedtime).\n\n'
      '• "Tchau" is casual; "adeus" is a more final goodbye; "até logo" and "até amanhã" mean see you later / tomorrow.\n\n'
      '• "Pois" means "right / I see" and is everywhere. "Fixe" means cool.\n\n'
      '• Pronunciation: unstressed vowels are swallowed, so "bom dia" sounds like "bõ DI-a" and "obrigado" like "oobri-GA-doo".',
      const Color(0xFF1F6FDB), const Color(0xFF1654A8), [
    Lesson('u1l1', 'Cumprimentos', [
      v('olá', 'hello|hi'), v('bom dia', 'good morning'), v('boa tarde', 'good afternoon'), v('boa noite', 'good night|good evening'), v('tudo bem?', 'all good?|how are you?'),
    ], [
      s('Olá, bom dia!', 'Hello, good morning!|Hi, good morning!'), s('Boa tarde!', 'Good afternoon!'),
      s('Olá, tudo bem?', 'Hello, how are you?|Hi, how are you?|Hello, all good?|Hi, all good?'), s('Olá, boa tarde!', 'Hello, good afternoon!|Hi, good afternoon!'),
    ]),
    Lesson('u1l2', 'Cortesia', [
      v('obrigado', 'thank you (man)|thank you'), v('obrigada', 'thank you (woman)|thank you'),
      v('por favor', 'please'), v('de nada', "you're welcome|you are welcome"), v('com licença', 'excuse me'),
    ], [
      s('Obrigado, bom dia!', 'Thank you, good morning!'), s('Por favor, obrigada.', 'Please, thank you.'),
      s('De nada, boa tarde!', "You're welcome, good afternoon!|You are welcome, good afternoon!"),
      s('Com licença, por favor.', 'Excuse me, please.'),
    ]),
    Lesson('u1l3', 'Respostas curtas', [
      v('sim', 'yes'), v('não', 'no'), v('talvez', 'maybe'), v('pois', 'right|yeah|exactly'), v('fixe', 'cool'),
    ], [
      s('Sim, obrigado.', 'Yes, thank you.'), s('Não, obrigada.', 'No, thank you.'),
      s('Fixe! Obrigado.', 'Cool! Thank you.'), s('Talvez, por favor.', 'Maybe, please.'),
    ]),
    Lesson('u1l4', 'Despedidas', [
      v('adeus', 'goodbye'), v('tchau', 'bye'), v('até logo', 'see you later'), v('até já', 'see you soon'), v('até amanhã', 'see you tomorrow'),
    ], [
      s('Adeus, boa noite!', 'Goodbye, good night!'),
      s('Até amanhã, boa noite!', 'See you tomorrow, good night!'), s('Tchau, até logo!', 'Bye, see you later!'),
      s('Adeus, até já!', 'Goodbye, see you soon!'),
    ]),
    Lesson('u1l5', 'Palavras úteis', [
      v('bem', 'well|good'), v('mal', 'badly|bad'), v('muito', 'very|a lot'), v('e', 'and'), v('mas', 'but'),
    ], [
      s('Bom dia! Tudo bem?', 'Good morning! All good?|Good morning! How are you?'), s('Muito bem, obrigado!', 'Very well, thank you!'),
      s('Não, mas está fixe.', "No, but it's cool.|No, but it is cool."), s('Sim e não.', 'Yes and no.'),
    ]),
  ]),
  Unit('Pessoas', 'Introduce yourself and others',
      '• In pt-PT "tu" is the normal informal "you": "tu és" (you are). "Você" sounds distant; use "o senhor / a senhora" to be polite.\n\n'
      '• Pronouns are often dropped: "Sou o Pedro" is as good as "Eu sou o Pedro". The verb ending tells who is speaking.\n\n'
      '• Pronouns come after the verb with a hyphen: "chamo-me" (I am called), not "me chamo". After "não" or a question word it goes before: "não me chamo", "Como te chamas?".\n\n'
      '• Nouns have gender and use articles: o rapaz, a rapariga. Adjectives agree: "ele é simpático", "ela é simpática".\n\n'
      '• "Ser" is for identity and origin: "Sou de Lisboa".',
      const Color(0xFF0E9F9A), const Color(0xFF0A7773), [
    Lesson('u2l1', 'Eu, tu, ele', [
      v('eu', 'I'), v('tu', 'you (informal)|you'), v('ele', 'he'), v('ela', 'she'), v('nós', 'we'),
    ], [
      s('Eu sou o Pedro.|Sou o Pedro.', 'I am Pedro.|I am Pedro|I\'m Pedro.'), s('Tu és a Maria.|És a Maria.', 'You are Maria.|You\'re Maria.'),
      s('Ele é português.', 'He is Portuguese.|He\'s Portuguese.'), s('Ela é portuguesa.', 'She is Portuguese.|She\'s Portuguese.'),
    ]),
    Lesson('u2l2', 'Pessoas', [
      v('o homem', 'the man'), v('a mulher', 'the woman'), v('o rapaz', 'the boy'), v('a rapariga', 'the girl'), v('o senhor', 'the gentleman|the man|sir'), v('a senhora', 'the lady|the woman|madam'), v('o amigo', 'the friend'),
    ], [
      s('O rapaz é simpático.', 'The boy is nice.'), s('A rapariga é alta.', 'The girl is tall.'), s('Ele é o meu amigo.', 'He is my friend.|He\'s my friend.'),
      s('O senhor é de Lisboa.', 'The gentleman is from Lisbon.|The man is from Lisbon.'), s('A senhora é simpática.', 'The lady is nice.'),
    ]),
    Lesson('u2l3', 'Apresentações', [
      v('chamo-me', 'my name is|i am called'), v('como te chamas?', "what's your name?|what is your name?"),
      v('o nome', 'the name|name'), v('prazer', 'pleasure|nice to meet you'), v('muito gosto', 'nice to meet you|pleased to meet you'),
    ], [
      s('Chamo-me Ana.|Eu chamo-me Ana.', 'My name is Ana.|I am called Ana.|I\'m called Ana.'), s('Como te chamas?', 'What is your name?|What\'s your name?'),
      s('Prazer em conhecer-te.', 'Nice to meet you.|Pleased to meet you.'), s('Qual é o teu nome?', 'What is your name?|What\'s your name?'),
    ]),
    Lesson('u2l4', 'Nacionalidades', [
      v('português', 'Portuguese (man)|Portuguese'), v('portuguesa', 'Portuguese (woman)|Portuguese'),
      v('inglês', 'English (man)|English'), v('inglesa', 'English (woman)|English'), v('brasileiro', 'Brazilian (man)|Brazilian'),
    ], [
      s('De onde és?', 'Where are you from?'), s('Sou de Lisboa.|Eu sou de Lisboa.', 'I am from Lisbon.|I\'m from Lisbon.'),
      s('Ela é inglesa, mas mora no Porto.|Ela é inglesa mas mora no Porto.', 'She is English, but she lives in Porto.|She\'s English, but she lives in Porto.'),
      s('Não sou brasileiro, sou português.|Eu não sou brasileiro, sou português.', 'I am not Brazilian, I am Portuguese.|I\'m not Brazilian, I\'m Portuguese.'),
    ]),
  ]),
  Unit('Comida e café', 'Order like a local at the café',
      '• Coffee words are different in Portugal: "uma bica" is an espresso (Lisbon), "um galão" is a tall milky coffee, "um garoto" is a small one with milk, "uma meia de leite" is half coffee, half milk.\n\n'
      '• To order politely say "Queria..." (I would like...) or "Pode trazer...?". Add "por favor" at the end.\n\n'
      '• "O pequeno-almoço" is breakfast, "a sandes" is a sandwich, "o sumo" is juice. Never "café da manhã" or "suco".\n\n'
      '• "Gosto de..." means I like: "Gosto de leite". The "de" is needed.\n\n'
      '• "Quanto é?" asks for the total price; "A conta, por favor" asks for the bill.',
      const Color(0xFFE0762B), const Color(0xFFB45614), [
    Lesson('u3l1', 'Pequeno-almoço', [
      v('o pequeno-almoço', 'the breakfast'), v('o pão', 'the bread|bread'), v('o leite', 'the milk|milk'),
      v('o café', 'the coffee|coffee'), v('a manteiga', 'the butter|butter'),
    ], [
      s('Queria um café, por favor.', 'I would like a coffee, please.|I would like a coffee please.|I\'d like a coffee, please.'), s('O pão é fresco.', 'The bread is fresh.'),
      s('Gosto de leite.|Eu gosto de leite.', 'I like milk.'), s('O pequeno-almoço é bom.', 'The breakfast is good.'),
    ]),
    Lesson('u3l2', 'Bebidas', [
      v('a bica', 'the espresso|espresso'), v('o galão', 'the milky coffee|milky coffee'), v('a água', 'the water|water'),
      v('o sumo', 'the juice|juice'), v('a cerveja', 'the beer|beer'),
    ], [
      s('Uma bica, por favor.', 'An espresso, please.|One espresso, please.'), s('Queria um galão e um sumo.', 'I would like a milky coffee and a juice.|I\'d like a milky coffee and a juice.'),
      s('Queria uma água sem gás.', 'I would like a still water.|I would like a water without gas.|I\'d like a still water.|I\'d like a water without gas.'), s('A cerveja é fresca.', 'The beer is cold.|The beer is fresh.'),
    ]),
    Lesson('u3l3', 'Lanche', [
      v('o pastel de nata', 'the custard tart'), v('a torrada', 'the toast|toast'), v('a sandes', 'the sandwich|sandwich'), v('o queijo', 'the cheese|cheese'), v('o fiambre', 'the ham|ham'),
    ], [
      s('Queria dois pastéis de nata.', 'I would like two custard tarts.|I\'d like two custard tarts.'), s('A sandes de queijo é boa.', 'The cheese sandwich is good.'),
      s('Quanto é?', 'How much is it?'), s('A conta, por favor.', 'The bill, please.|The check, please.'),
    ]),
    Lesson('u3l4', 'Almoço e jantar', [
      v('o peixe', 'the fish|fish'), v('a carne', 'the meat|meat'), v('o arroz', 'the rice|rice'),
      v('a sopa', 'the soup|soup'), v('a sobremesa', 'the dessert|dessert'),
    ], [
      s('Eu gosto de peixe.|Gosto de peixe.', 'I like fish.'), s('Queria a sopa do dia.', 'I would like the soup of the day.|I\'d like the soup of the day.'),
      s('Não como carne.|Eu não como carne.', 'I do not eat meat.|I don\'t eat meat.'), s('Tenho fome.|Eu tenho fome.', 'I am hungry.|I\'m hungry.'),
    ]),
  ]),
  Unit('Cidade e transportes', 'Get around town',
      '• Portugal says "o autocarro" (bus), "o comboio" (train) and "o elétrico" (tram), never "ônibus", "trem" or "bonde".\n\n'
      '• Ask "Onde fica...?" for "Where is...?" For events use "Onde é...?" ("Onde é a festa?").\n\n'
      '• "A casa de banho" is the toilet; "WC" works too. "O bilhete" is the ticket, "a paragem" the stop.\n\n'
      '• Say "apanhar" for catching transport: "Apanho o autocarro". Say "ir de" for the means: "Vou de comboio".\n\n'
      '• Contractions: a + o = ao ("vou ao hotel"), em + a = na ("na estação"), de + a = da ("perto da estação").',
      const Color(0xFF7A4FD3), const Color(0xFF5A35A8), [
    Lesson('u4l1', 'Transportes', [
      v('o autocarro', 'the bus|bus'), v('o comboio', 'the train|train'), v('o elétrico', 'the tram|tram'),
      v('o metro', 'the metro|metro|the subway'), v('o táxi', 'the taxi|taxi'),
    ], [
      s('O autocarro está na paragem.', 'The bus is at the stop.'), s('Eu vou de comboio.|Vou de comboio.', 'I go by train.|I am going by train.|I\'m going by train.'),
      s('O elétrico de Lisboa é amarelo.', 'The Lisbon tram is yellow.'), s('Apanho o metro.|Eu apanho o metro.', 'I take the metro.|I catch the metro.'),
    ]),
    Lesson('u4l2', 'Na estação', [
      v('a estação', 'the station|station'), v('a paragem', 'the stop|stop'), v('o bilhete', 'the ticket|ticket'), v('a linha', 'the line|line'), v('a saída', 'the exit|exit'),
    ], [
      s('Um bilhete, por favor.', 'A ticket, please.|One ticket, please.'), s('A estação fica na rua principal.', 'The station is on the main street.'),
      s('Onde é a paragem?', 'Where is the stop?|Where\'s the stop?'), s('A saída é por ali.', 'The exit is that way.|The exit is over there.'),
    ]),
    Lesson('u4l3', 'Direções', [
      v('à esquerda', 'to the left|on the left'), v('à direita', 'to the right|on the right'), v('em frente', 'straight ahead|ahead'),
      v('perto', 'near|close'), v('longe', 'far'),
    ], [
      s('Onde fica a casa de banho?', 'Where is the bathroom?|Where is the toilet?|Where\'s the bathroom?|Where\'s the toilet?'), s('Fica à direita.', 'It is on the right.|It is to the right.|It\'s on the right.|It\'s to the right.'),
      s('O hotel fica perto da estação.', 'The hotel is near the station.'), s('Siga em frente.', 'Go straight ahead.|Go straight on.'),
    ]),
    Lesson('u4l4', 'Lugares na cidade', [
      v('a rua', 'the street|street'), v('a praça', 'the square|square'), v('o supermercado', 'the supermarket|supermarket'), v('a farmácia', 'the pharmacy|pharmacy'), v('o banco', 'the bank|bank'), v('o hotel', 'the hotel|hotel'),
    ], [
      s('A farmácia está fechada.', 'The pharmacy is closed.'), s('Onde há um supermercado?', 'Where is there a supermarket?|Is there a supermarket?|Where\'s there a supermarket?'),
      s('O hotel é muito bonito.', 'The hotel is very beautiful.|The hotel is very pretty.'), s('A praça é grande.', 'The square is big.|The square is large.'),
    ]),
  ]),
  Unit('Família', 'Talk about the people you love',
      '• In pt-PT possessives usually take the article: "o meu pai" (my father), "a minha mãe", "os meus avós".\n\n'
      '• "Ter" means to have: "tenho" (I have), "tens" (you have), "tem" (he/she has). Age uses "ter": "Tenho vinte anos".\n\n'
      '• Ask "Quantos anos tens?" (How old are you?) and "Tens irmãos?" (Do you have siblings?). "Irmãos" can mean brothers or brothers and sisters.\n\n'
      '• The ending -ão is nasal: "irmão", "avô", "pão". Plural of masculine -ão is often -ãos: "irmãos".\n\n'
      '• Adjectives agree with the noun: "alto / alta", "velho / velha", "simpático / simpática".',
      const Color(0xFF2FA05A), const Color(0xFF1F7A42), [
    Lesson('u5l1', 'Pais e irmãos', [
      v('a família', 'the family|family'), v('o pai', 'the father|father|dad'), v('a mãe', 'the mother|mother|mum'),
      v('o irmão', 'the brother|brother'), v('a irmã', 'the sister|sister'),
    ], [
      s('Esta é a minha família.', 'This is my family.'), s('O meu pai é simpático.', 'My father is nice.|My dad is nice.'),
      s('A minha mãe é de Coimbra.', 'My mother is from Coimbra.|My mum is from Coimbra.'), s('Tenho um irmão e uma irmã.|Eu tenho um irmão e uma irmã.', 'I have a brother and a sister.'),
    ]),
    Lesson('u5l2', 'Avós e tios', [
      v('os avós', 'the grandparents|grandparents'), v('o avô', 'the grandfather|grandfather|grandpa'), v('a avó', 'the grandmother|grandmother|grandma'),
      v('o tio', 'the uncle|uncle'), v('a tia', 'the aunt|aunt'),
    ], [
      s('A minha avó cozinha muito bem.', 'My grandmother cooks very well.'), s('O meu tio mora no Porto.', 'My uncle lives in Porto.'),
      s('Os meus avós são simpáticos.', 'My grandparents are nice.'), s('A minha tia é professora.', 'My aunt is a teacher.'),
    ]),
    Lesson('u5l3', 'Mais família', [
      v('o filho', 'the son|son'), v('a filha', 'the daughter|daughter'), v('o marido', 'the husband|husband'),
      v('a esposa', 'the wife|wife'), v('o primo', 'the cousin|cousin'),
    ], [
      s('Tens filhos?|Tu tens filhos?', 'Do you have children?|Do you have kids?'), s('Tenho uma filha.|Eu tenho uma filha.', 'I have a daughter.'),
      s('O meu marido é médico.', 'My husband is a doctor.'), s('O meu primo tem dez anos.', 'My cousin is ten years old.|My cousin is ten.'),
    ]),
    Lesson('u5l4', 'Descrever pessoas', [
      v('alto', 'tall'), v('baixo', 'short|low'), v('velho', 'old'), v('novo', 'young|new'), v('simpático', 'nice|friendly'),
    ], [
      s('O meu irmão é alto.', 'My brother is tall.'), s('A avó é velha, mas é muito simpática.', 'The grandmother is old, but she is very nice.'),
      s('Ela é nova e simpática.', 'She is young and nice.|She\'s young and nice.'), s('Quantos anos tens?', 'How old are you?'),
    ]),
  ]),
  Unit('Casa e dia a dia', 'Home, objects and daily life',
      '• To say what you are doing now, pt-PT uses "estar a + infinitivo": "estou a comer" (I am eating). The Brazilian "estou comendo" sounds foreign in Portugal.\n\n'
      '• Daily routine verbs are regular: "acordo", "almoço", "janto", "trabalho". The tu form ends in -s: "acordas", "almoças".\n\n'
      '• "O telemóvel" (mobile phone), "o ecrã" (screen), "o frigorífico" (fridge): all different from Brazilian Portuguese.\n\n'
      '• Time of day: "de manhã", "à tarde", "à noite". "Às sete horas" means at seven o\'clock.\n\n'
      '• "Estar" is for location and temporary states: "O telemóvel está na mesa".',
      const Color(0xFFD6477A), const Color(0xFFA82F5B), [
    Lesson('u6l1', 'A casa', [
      v('a casa', 'the house|house|home'), v('o quarto', 'the bedroom|bedroom'), v('a sala', 'the living room|living room'), v('a cozinha', 'the kitchen|kitchen'), v('a casa de banho', 'the bathroom|bathroom|the toilet'),
    ], [
      s('A casa é pequena.', 'The house is small.'), s('Onde é a casa de banho?', 'Where is the bathroom?|Where\'s the bathroom?|Where is the toilet?'), s('O frigorífico está na cozinha.', 'The fridge is in the kitchen.'),
      s('O quarto é grande.', 'The bedroom is big.|The bedroom is large.'), s('Estou na sala.|Eu estou na sala.', 'I am in the living room.|I\'m in the living room.'),
    ]),
    Lesson('u6l2', 'O que estou a fazer', [
      v('estou a comer', 'i am eating|i\'m eating'), v('estou a beber', 'i am drinking|i\'m drinking'), v('estou a dormir', 'i am sleeping|i\'m sleeping'),
      v('estou a trabalhar', 'i am working|i\'m working'), v('estou a estudar', 'i am studying|i\'m studying'),
    ], [
      s('Estou a comer pão.|Eu estou a comer pão.', 'I am eating bread.|I\'m eating bread.'), s('Ela está a dormir.', 'She is sleeping.|She\'s sleeping.'),
      s('Estamos a beber café.', 'We are drinking coffee.|We\'re drinking coffee.'), s('Tu estás a trabalhar?', 'Are you working?'),
    ]),
    Lesson('u6l3', 'Objetos da casa', [
      v('a mesa', 'the table|table'), v('a cadeira', 'the chair|chair'), v('o frigorífico', 'the fridge|fridge'), v('a chave', 'the key|key'), v('o telemóvel', 'the mobile phone|mobile phone|the phone|phone|the cell phone'), v('o computador', 'the computer|computer'),
    ], [
      s('O telemóvel está na mesa.', 'The phone is on the table.|The mobile phone is on the table.'), s('A cadeira é nova.', 'The chair is new.'),
      s('Onde está a chave?', 'Where is the key?|Where\'s the key?'), s('Estou no computador.|Eu estou no computador.', 'I am on the computer.|I\'m on the computer.|I am at the computer.|I\'m at the computer.'),
    ]),
    Lesson('u6l4', 'Rotina diária', [
      v('acordar', 'to wake up'), v('tomar banho', 'to take a shower|to shower'), v('almoçar', 'to have lunch'),
      v('jantar', 'to have dinner'), v('ir para o trabalho', 'to go to work'),
    ], [
      s('Acordo às sete horas.|Eu acordo às sete horas.', 'I wake up at seven o\'clock.|I wake up at seven.'), s('Tomo banho de manhã.|Eu tomo banho de manhã.', 'I take a shower in the morning.'),
      s('Almoço à uma hora.|Eu almoço à uma hora.', 'I have lunch at one o\'clock.|I have lunch at one.'), s('Janto com a família.|Eu janto com a família.', 'I have dinner with my family.|I have dinner with the family.'),
    ]),
  ]),
  Unit('Números, dias e tempo', 'Count to ten, days of the week and the weather',
      '• Numbers: um/uma, dois/duas, três, quatro, cinco... "Um" and "dois" have feminine forms: "uma hora", "duas horas".\n\n'
      '• Time uses "são" for plural hours: "São três horas", but "É uma hora" and "É meio-dia".\n\n'
      '• Days of the week end in "-feira" (segunda-feira, terça-feira...) except sábado and domingo. Not capitalised.\n\n'
      '• Weather: "Está sol", "Está frio", "Está a chover", "Está calor" use "estar". "Faz frio" also works.\n\n'
      '• Say "no sábado" (on Saturday) and "ao domingo" (on Sundays, repeated).',
      const Color(0xFF2E8BC0), const Color(0xFF1D6A96), [
    Lesson('u7l1', 'Um a cinco', [
      v('um', 'one'), v('dois', 'two'), v('três', 'three'), v('quatro', 'four'), v('cinco', 'five'),
    ], [
      s('Tenho dois irmãos.|Eu tenho dois irmãos.', 'I have two brothers.|I have two siblings.'), s('São três horas.', 'It is three o\'clock.|It is three.|It\'s three o\'clock.|It\'s three.'),
      s('Queria quatro pastéis de nata.', 'I would like four custard tarts.|I\'d like four custard tarts.'), s('Tenho cinco euros.|Eu tenho cinco euros.', 'I have five euros.'),
    ]),
    Lesson('u7l2', 'Seis a dez', [
      v('seis', 'six'), v('sete', 'seven'), v('oito', 'eight'), v('nove', 'nine'), v('dez', 'ten'),
    ], [
      s('Tenho dez euros.|Eu tenho dez euros.', 'I have ten euros.'), s('O comboio sai às oito.', 'The train leaves at eight.'),
      s('A casa tem seis quartos.', 'The house has six bedrooms.'), s('São nove horas.', 'It is nine o\'clock.|It is nine.|It\'s nine o\'clock.|It\'s nine.'),
    ]),
    Lesson('u7l3', 'Dias da semana', [
      v('segunda-feira', 'Monday'), v('terça-feira', 'Tuesday'), v('quarta-feira', 'Wednesday'), v('quinta-feira', 'Thursday'), v('sexta-feira', 'Friday'), v('sábado', 'Saturday'), v('domingo', 'Sunday'),
    ], [
      s('Hoje é segunda-feira.', 'Today is Monday.'), s('Amanhã é terça-feira.', 'Tomorrow is Tuesday.'),
      s('No sábado vou à praia.', 'On Saturday I go to the beach.|On Saturday I am going to the beach.|On Saturday I\'m going to the beach.'), s('No domingo estou em casa.|Domingo estou em casa.', 'On Sunday I am at home.|Sunday I am at home.|On Sunday I\'m at home.|Sunday I\'m at home.'),
    ]),
    Lesson('u7l4', 'O tempo', [
      v('o sol', 'the sun|sun'), v('a chuva', 'the rain|rain'), v('o vento', 'the wind|wind'),
      v('frio', 'cold'), v('quente', 'hot|warm'),
    ], [
      s('Hoje está sol.', 'It is sunny today.|Today is sunny.|It\'s sunny today.'), s('Está a chover.', 'It is raining.|It\'s raining.'),
      s('Está frio no Porto.', 'It is cold in Porto.|It\'s cold in Porto.'), s('Hoje está calor.', 'It is hot today.|Today is hot.|It\'s hot today.'),
    ]),
  ]),
  Unit('Lazer e viagens', 'Explore Portugal',
      '• Places: "Lisboa", "o Porto", "o Algarve", "os Açores" and "a Madeira". Use "em" for being there ("em Lisboa") and "ir a / ir para" for going.\n\n'
      '• "Ir" is irregular: vou, vais, vai, vamos, vão. "Vamos à praia!" means Let us go to the beach!\n\n'
      '• "Fado" is traditional Portuguese music; "saudade" is its mood, a mix of longing and love.\n\n'
      '• Beach talk: "ir à praia", "o mar", "nadar", "o chapéu de sol". Safe trip: "Boa viagem!"\n\n'
      '• "Preciso de" means I need: always with "de". "Preciso do passaporte" (de + o = do).',
      const Color(0xFFD94A3D), const Color(0xFFA83228), [
    Lesson('u8l1', 'Lugares de Portugal', [
      v('Lisboa', 'Lisbon'), v('o Porto', 'Porto'), v('o Algarve', 'the Algarve|Algarve'),
      v('os Açores', 'the Azores|Azores'), v('a Madeira', 'Madeira'),
    ], [
      s('Eu moro em Lisboa.|Moro em Lisboa.', 'I live in Lisbon.'), s('O Porto é uma cidade bonita.', 'Porto is a beautiful city.|Porto is a pretty city.'),
      s('Vou ao Algarve no verão.|Eu vou ao Algarve no verão.', 'I am going to the Algarve in the summer.|I go to the Algarve in summer.|I\'m going to the Algarve in the summer.'), s('Os Açores são lindos.', 'The Azores are beautiful.|The Azores are lovely.'),
    ]),
    Lesson('u8l2', 'Na praia', [
      v('a praia', 'the beach|beach'), v('o mar', 'the sea|sea'), v('a areia', 'the sand|sand'),
      v('o chapéu de sol', 'the beach umbrella|beach umbrella|the parasol'), v('nadar', 'to swim'),
    ], [
      s('Vamos à praia!', "Let's go to the beach!|Let us go to the beach!"), s('O mar está frio.', 'The sea is cold.'),
      s('Gosto de nadar.|Eu gosto de nadar.', 'I like to swim.|I like swimming.'), s('A areia é quente.', 'The sand is hot.|The sand is warm.'),
    ]),
    Lesson('u8l3', 'Cultura', [
      v('o fado', 'fado'), v('a guitarra', 'the guitar|guitar'), v('o museu', 'the museum|museum'),
      v('o castelo', 'the castle|castle'), v('a música', 'the music|music'),
    ], [
      s('Gosto de ouvir fado.|Eu gosto de ouvir fado.', 'I like to listen to fado.|I like listening to fado.'), s('O castelo é muito antigo.', 'The castle is very old.'),
      s('O museu fecha às seis.', 'The museum closes at six.'), s('Quero ver um concerto de fado.|Eu quero ver um concerto de fado.', 'I want to see a fado concert.'),
    ]),
    Lesson('u8l4', 'Viagem', [
      v('a viagem', 'the trip|trip|the journey'), v('o aeroporto', 'the airport|airport'), v('a mala', 'the suitcase|suitcase'),
      v('o passaporte', 'the passport|passport'), v('as férias', 'the holidays|holidays|vacation'),
    ], [
      s('Estou de férias.|Eu estou de férias.', 'I am on holiday.|I am on vacation.|I\'m on holiday.|I\'m on vacation.'), s('A mala está no hotel.', 'The suitcase is at the hotel.|The suitcase is in the hotel.'),
      s('Preciso do passaporte.|Eu preciso do passaporte.', 'I need the passport.'), s('Boa viagem!', 'Have a good trip!|Bon voyage!'),
    ]),
  ]),
];

/// [list] with extra units put after the unit of the given number (its place in the first version of the course).
List<Unit> _with(List<Unit> list, Map<int, List<Unit>> after) => [
      for (final u in list) ...[u, ...?after[u.number]],
    ];

final _a1 = _with(_baseUnits, {
  2: [unitPresentBasics],
  3: [unitGroceries],
  6: [unitWhereHowMuch, unitPresentDaily],
  7: [unitAroundMe, unitNumbers, unitDates],
});
final _a2 = _with([...unitsA, ...unitsB, ...unitsC], {
  9: [unitDescribe],
  17: [unitPastCommon],
  21: [unitTensesTogether],
});
final _b1 = _with([...unitsD, ...unitsE], {
  25: [unitHadDone],
});

final List<Unit> units = [..._a1, ..._a2, ..._b1, ...unitsF, ...unitsG];

/// CEFR sections as (level, first unit index, end unit index exclusive).
final List<(String, int, int)> cefrSections = [
  ('A1', 0, _a1.length),
  ('A2', _a1.length, _a1.length + _a2.length),
  ('B1', _a1.length + _a2.length, _a1.length + _a2.length + _b1.length),
  ('B2', _a1.length + _a2.length + _b1.length, units.length),
];

/// Units move when new ones are added, so everything saved about a unit uses its number, which never changes.
final Map<int, int> _placeOf = {for (var i = 0; i < units.length; i++) units[i].number: i};
int unitPlace(int number) => _placeOf[number] ?? -1;

/// CEFR level of a unit index.
String cefrOf(int unitIndex) => cefrSections.firstWhere((s) => unitIndex >= s.$2 && unitIndex < s.$3, orElse: () => cefrSections.last).$1;

final List<Lesson> allLessons = [for (final u in units) ...u.lessons];

/// Position of each lesson in [allLessons], by id.
final Map<String, int> lessonIndex = {for (var i = 0; i < allLessons.length; i++) allLessons[i].id: i};
