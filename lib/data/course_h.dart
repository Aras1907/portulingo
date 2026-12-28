import 'package:flutter/material.dart';
import '../models.dart';
import 'builders.dart';

// The tenses used every day, numbers and dates. course.dart puts each unit where it belongs on the path.

final unitPresentBasics = Unit('Presente: verbos essenciais', 'I am, I have, I go, I want, I can',
    '• The present tense says what is true now or what you do regularly. These are the verbs you will hear most in Portugal.\n\n'
    '• Two verbs mean "to be". "Ser" is for who or what someone is: "Sou estudante". "Estar" is for how or where someone is right now: "Estou em casa".\n\n'
    '• The ending shows who is speaking, so "eu", "tu" and "nós" are usually left out: "Tenho tempo", "Vamos embora".\n\n'
    '• "Ter de" + infinitive means "to have to": "Temos de ir" (we have to go).\n\n'
    '• "Precisar" needs "de": "Preciso de ajuda" (I need help).\n\n'
    '• "Tem" and "têm" sound almost the same. The accent marks the plural: "ela tem", "elas têm".',
    const Color(0xFF137E6D), const Color(0xFF0B5B4E), [
  Lesson('u45l1', 'Ser: quem sou', [
    v('sou', 'I am (who)|I am'), v('és', 'you are (who)|you are'), v('é', 'he is (who)|he is|she is|it is'),
    v('somos', 'we are (who)|we are'), v('são', 'they are (who)|they are'),
  ], [
    s('Sou estudante.|Eu sou estudante.', 'I am a student.|I\'m a student.'),
    s('És muito simpático.|Tu és muito simpático.|És muito simpática.|Tu és muito simpática.', 'You are very nice.|You\'re very nice.|You are very friendly.'),
    s('O Rui é o meu irmão.', 'Rui is my brother.'),
    s('Somos amigos.|Nós somos amigos.|Somos amigas.', 'We are friends.|We\'re friends.'),
    s('Eles são de Braga.|São de Braga.', 'They are from Braga.|They\'re from Braga.'),
  ]),
  Lesson('u45l2', 'Estar: como e onde estou', [
    v('estou', 'I am (right now)|I am'), v('estás', 'you are (right now)|you are'), v('está', 'he is (right now)|he is|she is|it is'),
    v('estamos', 'we are (right now)|we are'), v('estão', 'they are (right now)|they are'),
  ], [
    s('Estou cansado.|Estou cansada.|Eu estou cansado.|Eu estou cansada.', 'I am tired.|I\'m tired.'),
    s('Onde estás?|Onde é que estás?', 'Where are you?'),
    s('O café está quente.', 'The coffee is hot.'),
    s('Estamos em casa.|Nós estamos em casa.', 'We are at home.|We\'re at home.|We are home.'),
    s('Eles estão na praia.|Estão na praia.', 'They are at the beach.|They\'re at the beach.|They are on the beach.'),
  ]),
  Lesson('u45l3', 'Ter: o que tenho', [
    v('tenho', 'I have'), v('tens', 'you have'), v('tem', 'he has|she has|it has'), v('temos', 'we have'), v('têm', 'they have'),
  ], [
    s('Tenho uma pergunta.|Eu tenho uma pergunta.', 'I have a question.'),
    s('Tens tempo?|Tu tens tempo?', 'Do you have time?|Have you got time?'),
    s('A Ana tem dois filhos.', 'Ana has two children.|Ana has two sons.|Ana has two kids.'),
    s('Temos de ir.|Nós temos de ir.', 'We have to go.|We must go.'),
    s('Eles têm um carro novo.|Têm um carro novo.', 'They have a new car.'),
  ]),
  Lesson('u45l4', 'Ir: para onde vou', [
    v('vou', 'I go|I am going'), v('vais', 'you go|you are going'), v('vai', 'he goes|she goes|he is going|she is going'),
    v('vamos', 'we go|we are going|let\'s go'), v('vão', 'they go|they are going'),
  ], [
    s('Vou para casa.|Eu vou para casa.', 'I am going home.|I\'m going home.|I go home.'),
    s('Para onde vais?|Aonde vais?|Onde vais?', 'Where are you going?|Where do you go?'),
    s('O Rui vai ao supermercado.', 'Rui is going to the supermarket.|Rui goes to the supermarket.'),
    s('Vamos embora!', 'Let\'s go!|Let us go!|Let\'s leave!'),
    s('Eles vão ao cinema.|Vão ao cinema.', 'They are going to the cinema.|They\'re going to the cinema.|They go to the cinema.|They are going to the movies.'),
  ]),
  Lesson('u45l5', 'Quero, posso, sei', [
    v('quero', 'I want'), v('posso', 'I can|I may'), v('sei', 'I know'), v('preciso de', 'I need'), v('faço', 'I do|I make'),
  ], [
    s('Quero aprender português.|Eu quero aprender português.', 'I want to learn Portuguese.'),
    s('Posso entrar?', 'Can I come in?|May I come in?'),
    s('Não sei.|Eu não sei.', 'I do not know.|I don\'t know.'),
    s('Preciso de ajuda.|Eu preciso de ajuda.', 'I need help.'),
    s('Faço o jantar todos os dias.|Eu faço o jantar todos os dias.', 'I make dinner every day.|I cook dinner every day.'),
  ]),
]);

final unitPresentDaily = Unit('Presente: verbos do dia a dia', 'What you do, say and ask every day',
    '• Regular endings. -AR: falo, falas, fala, falamos, falam. -ER: como, comes, come, comemos, comem. -IR: abro, abres, abre, abrimos, abrem.\n\n'
    '• Many common verbs only change in "eu": "ver" → vejo, "vir" → venho, "dar" → dou, "dizer" → digo, "sair" → saio. The "tu" form almost always ends in -s: "vês", "vens", "dás".\n\n'
    '• For something happening right now, Portugal says "estar a" + infinitive: "Estou a ver televisão" (I am watching television).\n\n'
    '• "Não percebo" is the everyday way to say "I don\'t understand".\n\n'
    '• Questions keep the normal word order. Only your voice goes up: "Queres um café?".',
    const Color(0xFFC2415B), const Color(0xFF8F2C41), [
  Lesson('u46l1', 'Verbos em -ar', [
    v('falo', 'I speak|I talk'), v('trabalho', 'I work'), v('moro', 'I live'), v('gosto de', 'I like'), v('compro', 'I buy'),
  ], [
    s('Falo um pouco de português.|Eu falo um pouco de português.', 'I speak a little Portuguese.|I speak a bit of Portuguese.'),
    s('Trabalho em casa.|Eu trabalho em casa.', 'I work from home.|I work at home.'),
    s('Moras aqui perto?|Tu moras aqui perto?', 'Do you live near here?|Do you live nearby?'),
    s('Não gosto de esperar.|Eu não gosto de esperar.', 'I do not like waiting.|I don\'t like waiting.|I do not like to wait.|I don\'t like to wait.'),
    s('Compramos pão todos os dias.|Nós compramos pão todos os dias.', 'We buy bread every day.'),
  ]),
  Lesson('u46l2', 'Verbos em -er e -ir', [
    v('como', 'I eat'), v('bebo', 'I drink'), v('escrevo', 'I write'), v('abro', 'I open'), v('percebo', 'I understand'),
  ], [
    s('Como sopa ao jantar.|Eu como sopa ao jantar.', 'I eat soup for dinner.|I have soup for dinner.|I eat soup at dinner.'),
    s('Bebes café ou chá?|Tu bebes café ou chá?', 'Do you drink coffee or tea?'),
    s('Não percebo. Podes repetir?', 'I do not understand. Can you repeat?|I don\'t understand. Can you repeat?|I don\'t understand. Can you repeat that?'),
    s('A loja abre às nove.', 'The shop opens at nine.|The store opens at nine.'),
    s('Escrevo muitas mensagens.|Eu escrevo muitas mensagens.', 'I write many messages.|I write a lot of messages.|I write lots of messages.'),
  ]),
  Lesson('u46l3', 'Vejo, venho, dou, digo', [
    v('vejo', 'I see|I watch'), v('venho', 'I come'), v('dou', 'I give'), v('digo', 'I say|I tell'), v('saio', 'I leave|I go out'),
  ], [
    s('Vejo um filme à noite.|Eu vejo um filme à noite.', 'I watch a film in the evening.|I watch a film at night.|I watch a movie at night.|I watch a movie in the evening.'),
    s('Venho de autocarro.|Eu venho de autocarro.', 'I come by bus.'),
    s('Dou aulas numa escola.|Eu dou aulas numa escola.', 'I teach at a school.|I teach in a school.|I give classes at a school.'),
    s('Digo sempre a verdade.|Eu digo sempre a verdade.', 'I always tell the truth.'),
    s('A que horas sais do trabalho?', 'What time do you leave work?|At what time do you leave work?|What time do you get off work?'),
  ]),
  Lesson('u46l4', 'Perguntas do dia a dia', [
    v('queres', 'you want'), v('podes', 'you can'), v('sabes', 'you know'), v('achas', 'you think'), v('fazes', 'you do|you make'),
  ], [
    s('Queres um café?|Tu queres um café?', 'Do you want a coffee?|Would you like a coffee?'),
    s('Podes ajudar-me?|Podes-me ajudar?|Tu podes ajudar-me?', 'Can you help me?|Could you help me?'),
    s('Sabes onde fica o banco?|Tu sabes onde fica o banco?', 'Do you know where the bank is?'),
    s('O que achas?|O que é que achas?', 'What do you think?'),
    s('O que fazes ao fim de semana?|O que é que fazes ao fim de semana?', 'What do you do at the weekend?|What do you do on the weekend?|What do you do on weekends?|What do you do at weekends?'),
  ]),
  Lesson('u46l5', 'O que está a acontecer?', [
    v('estou a ver', 'I am watching|I am seeing'), v('estás a ouvir', 'you are listening|you are hearing'),
    v('está a falar', 'he is talking|she is talking|he is speaking|she is speaking'), v('estamos a aprender', 'we are learning'),
    v('estão a brincar', 'they are playing|they are joking'),
  ], [
    s('Estou a ver televisão.|Eu estou a ver televisão.', 'I am watching television.|I\'m watching television.|I am watching TV.|I\'m watching TV.'),
    s('Estás a ouvir-me?|Tu estás a ouvir-me?', 'Can you hear me?|Are you listening to me?|Do you hear me?'),
    s('Ela está a falar ao telefone.|Está a falar ao telefone.', 'She is talking on the phone.|She\'s talking on the phone.|She is speaking on the phone.'),
    s('Estamos a aprender português.|Nós estamos a aprender português.', 'We are learning Portuguese.|We\'re learning Portuguese.'),
    s('O que estás a fazer?|O que é que estás a fazer?', 'What are you doing?'),
  ]),
]);

final unitNumbers = Unit('Números até um milhão', 'Prices, ages and bigger numbers',
    '• From 16 to 19 the numbers are built with "dez": "dezasseis", "dezassete", "dezoito", "dezanove".\n\n'
    '• Join tens and units with "e": "vinte e um" (21), "trinta e cinco" (35), "noventa e nove" (99).\n\n'
    '• 100 on its own is "cem". Before a smaller number it becomes "cento": "cento e vinte" (120).\n\n'
    '• "Um", "dois" and the hundreds agree with the noun: "duas pessoas", "duzentas pessoas", "quinhentos euros".\n\n'
    '• 1000 is just "mil", never "um mil". After "milhão" you need "de": "um milhão de euros".',
    const Color(0xFF3E63DD), const Color(0xFF2A459E), [
  Lesson('u47l1', 'Onze a quinze', [
    v('onze', 'eleven|11'), v('doze', 'twelve|12'), v('treze', 'thirteen|13'), v('catorze', 'fourteen|14'), v('quinze', 'fifteen|15'),
  ], [
    s('São doze euros.', 'It is twelve euros.|It\'s twelve euros.|That is twelve euros.|That\'s twelve euros.'),
    s('O meu filho tem treze anos.', 'My son is thirteen years old.|My son is thirteen.'),
    s('O autocarro sai às onze.', 'The bus leaves at eleven.'),
    s('A turma tem catorze alunos.', 'The class has fourteen students.|The class has fourteen pupils.'),
    s('Espero há quinze minutos.', 'I have been waiting for fifteen minutes.|I\'ve been waiting for fifteen minutes.'),
  ]),
  Lesson('u47l2', 'Dezasseis a vinte', [
    v('dezasseis', 'sixteen|16'), v('dezassete', 'seventeen|17'), v('dezoito', 'eighteen|18'), v('dezanove', 'nineteen|19'), v('vinte', 'twenty|20'),
  ], [
    s('Tenho dezoito anos.|Eu tenho dezoito anos.', 'I am eighteen years old.|I\'m eighteen years old.|I am eighteen.|I\'m eighteen.'),
    s('O bilhete custa dezasseis euros.', 'The ticket costs sixteen euros.'),
    s('Moro no número dezassete.|Eu moro no número dezassete.', 'I live at number seventeen.'),
    s('Hoje é dia dezanove.', 'Today is the nineteenth.|It is the nineteenth today.|It\'s the nineteenth today.'),
    s('A sala tem vinte cadeiras.', 'The room has twenty chairs.'),
  ]),
  Lesson('u47l3', 'Trinta a noventa', [
    v('trinta', 'thirty|30'), v('quarenta', 'forty|40'), v('cinquenta', 'fifty|50'), v('sessenta', 'sixty|60'),
    v('setenta', 'seventy|70'), v('oitenta', 'eighty|80'), v('noventa', 'ninety|90'),
  ], [
    s('Custa trinta euros.', 'It costs thirty euros.'),
    s('São quarenta euros, por favor.', 'That is forty euros, please.|That\'s forty euros, please.|It is forty euros, please.|It\'s forty euros, please.'),
    s('A minha mãe tem cinquenta anos.', 'My mother is fifty years old.|My mother is fifty.|My mum is fifty.|My mom is fifty.'),
    s('Uma hora tem sessenta minutos.', 'An hour has sixty minutes.|One hour has sixty minutes.'),
    s('O meu avô tem oitenta e dois anos.', 'My grandfather is eighty-two years old.|My grandfather is eighty-two.|My grandpa is eighty-two.'),
  ]),
  Lesson('u47l4', 'Cem, mil, um milhão', [
    v('cem', 'a hundred|one hundred|100'), v('duzentos', 'two hundred|200'), v('quinhentos', 'five hundred|500'),
    v('mil', 'a thousand|one thousand|1000'), v('um milhão', 'a million|one million'),
  ], [
    s('Tens troco de cem euros?', 'Do you have change for a hundred euros?|Do you have change for one hundred euros?'),
    s('Fica a duzentos metros.', 'It is two hundred metres away.|It\'s two hundred metres away.|It is two hundred meters away.|It\'s two hundred meters away.'),
    s('A renda são quinhentos euros.|A renda é quinhentos euros.', 'The rent is five hundred euros.'),
    s('Ganho mil euros por mês.|Eu ganho mil euros por mês.', 'I earn a thousand euros a month.|I earn one thousand euros a month.|I earn a thousand euros per month.|I make a thousand euros a month.'),
    s('A cidade tem um milhão de pessoas.', 'The city has a million people.|The city has one million people.'),
  ]),
]);

final unitDates = Unit('Horas e datas', 'Tell the time, months and dates',
    '• Ask "Que horas são?". Answer "É uma hora" for one o\'clock and "São duas, três, quatro..." for the rest.\n\n'
    '• Minutes: "São duas e dez" (2:10), "e um quarto" (quarter past), "e meia" (half past), "São dez para as três" (2:50).\n\n'
    '• "A que horas?" (at what time?) is answered with "à" or "às": "à uma", "às oito", but "ao meio-dia".\n\n'
    '• Months are written with a small letter and use "em": "em maio". Dates use "de": "10 de junho de 2026".\n\n'
    '• In speech, "ao meio-dia" is the usual word for twelve noon, and "à meia-noite" for midnight.',
    const Color(0xFFB4690E), const Color(0xFF854C08), [
  Lesson('u51l1', 'Que horas são?', [
    v('a hora', 'the time|the hour|hour|time'), v('o minuto', 'the minute|minute'), v('e meia', 'half past'),
    v('e um quarto', 'quarter past|a quarter past'), v('o meio-dia', 'noon|midday'),
  ], [
    s('Que horas são?', 'What time is it?|What is the time?|What\'s the time?'),
    s('É uma e meia.', 'It is half past one.|It\'s half past one.|It is one thirty.|It\'s one thirty.'),
    s('São dez e um quarto.', 'It is quarter past ten.|It\'s quarter past ten.|It is a quarter past ten.|It\'s a quarter past ten.'),
    s('Volto daqui a cinco minutos.|Eu volto daqui a cinco minutos.', 'I will be back in five minutes.|I\'ll be back in five minutes.|I am coming back in five minutes.'),
    s('Almoçamos ao meio-dia.|Nós almoçamos ao meio-dia.', 'We have lunch at noon.|We have lunch at midday.|We eat lunch at noon.'),
  ]),
  Lesson('u51l2', 'Hoje, ontem, amanhã', [
    v('hoje', 'today'), v('ontem', 'yesterday'), v('amanhã', 'tomorrow'), v('agora', 'now'), v('mais tarde', 'later'),
  ], [
    s('O que fazes hoje?|O que é que fazes hoje?', 'What are you doing today?|What do you do today?'),
    s('Ontem foi domingo.', 'Yesterday was Sunday.'),
    s('Amanhã não trabalho.|Amanhã eu não trabalho.', 'I am not working tomorrow.|I\'m not working tomorrow.|I do not work tomorrow.|I don\'t work tomorrow.|Tomorrow I am not working.|Tomorrow I do not work.'),
    s('Agora não posso.', 'I can\'t right now.|I cannot right now.|I can\'t now.|Now I can\'t.|I cannot now.'),
    s('Falamos mais tarde.', 'We will talk later.|We\'ll talk later.|We talk later.|Let\'s talk later.'),
  ]),
  Lesson('u51l3', 'Janeiro a junho', [
    v('janeiro', 'January'), v('fevereiro', 'February'), v('março', 'March'), v('abril', 'April'), v('maio', 'May'), v('junho', 'June'),
  ], [
    s('Janeiro é o primeiro mês do ano.', 'January is the first month of the year.'),
    s('O Carnaval é em fevereiro.', 'Carnival is in February.'),
    s('A primavera começa em março.', 'Spring begins in March.|Spring starts in March.'),
    s('Em abril chove muito.', 'In April it rains a lot.|It rains a lot in April.'),
    s('O meu aniversário é em maio.', 'My birthday is in May.'),
    s('As aulas acabam em junho.', 'Classes end in June.|Classes finish in June.|School ends in June.'),
  ]),
  Lesson('u51l4', 'Julho a dezembro', [
    v('julho', 'July'), v('agosto', 'August'), v('setembro', 'September'), v('outubro', 'October'), v('novembro', 'November'), v('dezembro', 'December'),
  ], [
    s('Em julho vamos à praia.|Em julho nós vamos à praia.', 'In July we go to the beach.|In July we are going to the beach.|We go to the beach in July.'),
    s('Vou de férias em agosto.|Eu vou de férias em agosto.', 'I am going on holiday in August.|I\'m going on holiday in August.|I go on holiday in August.|I am going on vacation in August.|I\'m going on vacation in August.'),
    s('As aulas começam em setembro.', 'Classes start in September.|Classes begin in September.|School starts in September.'),
    s('Em outubro já faz frio.', 'In October it is already cold.|It is already cold in October.|It\'s already cold in October.'),
    s('Comemos castanhas em novembro.|Nós comemos castanhas em novembro.', 'We eat chestnuts in November.'),
    s('O Natal é em dezembro.|Em dezembro é Natal.', 'Christmas is in December.|In December it is Christmas.'),
  ]),
  Lesson('u51l5', 'Dias, meses e anos', [
    v('o dia', 'the day|day'), v('a semana', 'the week|week'), v('o mês', 'the month|month'), v('o ano', 'the year|year'), v('o aniversário', 'the birthday|birthday|the anniversary'),
  ], [
    s('Que dia é hoje?', 'What day is it today?|What day is today?|What day is it?'),
    s('Esta semana estou ocupado.|Esta semana estou ocupada.', 'I am busy this week.|I\'m busy this week.|This week I am busy.|This week I\'m busy.'),
    s('Pago a renda uma vez por mês.|Eu pago a renda uma vez por mês.', 'I pay the rent once a month.|I pay rent once a month.'),
    s('Feliz ano novo!', 'Happy New Year!'),
    s('Quando é o teu aniversário?', 'When is your birthday?|When\'s your birthday?'),
  ]),
]);

final unitPastCommon = Unit('Passado: verbos mais usados', 'The past forms you hear every day',
    '• The "pretérito perfeito" is for finished actions. It covers both "I did" and "I have done": "Já comi" means "I have already eaten".\n\n'
    '• The most common verbs are irregular: dizer → disse, vir → vim, fazer → fiz, poder → pude, querer → quis, saber → soube, pôr → pus, trazer → trouxe.\n\n'
    '• In the irregular ones "eu" and "ele" can be the same ("eu disse", "ele disse") or differ by one vowel: "eu fiz, ele fez", "eu tive, ele teve", "eu vim, ele veio".\n\n'
    '• "Soube" often means "I found out", and "não quis" means "I refused" or "I did not mean to".\n\n'
    '• "Já" (already), "ainda não" (not yet) and "nunca" (never) go before the verb.',
    const Color(0xFF8A4FBF), const Color(0xFF64368E), [
  Lesson('u48l1', 'Dizer, ver, vir', [
    v('disseste', 'you said'), v('disseram', 'they said'), v('viste', 'you saw'), v('vim', 'I came'), v('veio', 'he came|she came|it came'),
  ], [
    s('O que disseste?|O que é que disseste?', 'What did you say?'),
    s('Disseram que sim.|Eles disseram que sim.', 'They said yes.'),
    s('Viste o jogo ontem?|Tu viste o jogo ontem?', 'Did you see the game yesterday?|Did you watch the game yesterday?|Did you see the match yesterday?|Did you watch the match yesterday?'),
    s('Vim de carro.|Eu vim de carro.', 'I came by car.'),
    s('O Rui não veio.', 'Rui did not come.|Rui didn\'t come.'),
  ]),
  Lesson('u48l2', 'Fazer, ter, estar', [
    v('fizeste', 'you did|you made'), v('fez', 'he did|he made|she did|she made'), v('teve', 'he had|she had|it had'),
    v('tivemos', 'we had'), v('esteve', 'he was|she was|it was|he has been'),
  ], [
    s('O que fizeste hoje?|O que é que fizeste hoje?', 'What did you do today?|What have you done today?'),
    s('A minha mãe fez um bolo.', 'My mother made a cake.|My mum made a cake.|My mom made a cake.|My mother baked a cake.'),
    s('Ela teve uma boa ideia.|Teve uma boa ideia.', 'She had a good idea.'),
    s('Tivemos muita sorte.|Nós tivemos muita sorte.', 'We were very lucky.|We had a lot of luck.'),
    s('Ela esteve doente.|Esteve doente.', 'She was ill.|She was sick.|She has been ill.|She has been sick.'),
  ]),
  Lesson('u48l3', 'Pude, quis, soube, pus, trouxe', [
    v('pude', 'I could (managed to)|I could|I was able to'), v('quis', 'I wanted (once)|I wanted|he wanted|she wanted'), v('soube', 'I found out|I knew|he found out|she found out'),
    v('pus', 'I put (past)|I put'), v('trouxe', 'I brought|he brought|she brought'),
  ], [
    s('Não pude ir.|Eu não pude ir.', 'I could not go.|I couldn\'t go.|I was not able to go.'),
    s('Não quis dizer isso.|Eu não quis dizer isso.', 'I did not mean that.|I didn\'t mean that.|I did not want to say that.|I didn\'t want to say that.'),
    s('Só soube ontem.|Eu só soube ontem.', 'I only found out yesterday.|I only knew yesterday.'),
    s('Pus as chaves na mesa.|Eu pus as chaves na mesa.', 'I put the keys on the table.'),
    s('Trouxe vinho para o jantar.|Eu trouxe vinho para o jantar.', 'I brought wine for dinner.|I brought wine for the dinner.'),
  ]),
  Lesson('u48l4', 'Cheguei, fiquei, encontrei', [
    v('cheguei', 'I arrived|I got here'), v('fiquei', 'I stayed'), v('encontrei', 'I found|I met'), v('gostei', 'I liked it|I liked'), v('esqueci-me', 'I forgot'),
  ], [
    s('Cheguei agora.|Eu cheguei agora.', 'I just arrived.|I have just arrived.|I\'ve just arrived.|I arrived now.'),
    s('Fiquei em casa.|Eu fiquei em casa.', 'I stayed at home.|I stayed home.'),
    s('Encontrei o teu telemóvel.|Eu encontrei o teu telemóvel.', 'I found your phone.|I found your mobile phone.|I found your mobile.|I found your cell phone.'),
    s('Gostaste do filme?|Tu gostaste do filme?', 'Did you like the film?|Did you like the movie?'),
    s('Esqueci-me das chaves.|Eu esqueci-me das chaves.', 'I forgot the keys.|I forgot my keys.'),
  ]),
  Lesson('u48l5', 'Já, ainda não, nunca', [
    v('já', 'already|yet|now'), v('ainda não', 'not yet'), v('nunca', 'never'), v('há pouco', 'a little while ago|just now'), v('no outro dia', 'the other day'),
  ], [
    s('Já comeste?|Tu já comeste?', 'Have you eaten yet?|Have you eaten?|Have you already eaten?|Did you eat already?|Did you eat yet?'),
    s('Ainda não acabei.|Eu ainda não acabei.', 'I have not finished yet.|I haven\'t finished yet.|I did not finish yet.|I didn\'t finish yet.'),
    s('Nunca fui a Évora.|Eu nunca fui a Évora.', 'I have never been to Évora.|I\'ve never been to Évora.|I never went to Évora.'),
    s('Ele saiu há pouco.|Saiu há pouco.', 'He left a little while ago.|He just left.|He left just now.|He has just left.'),
    s('No outro dia vi a Rita.', 'The other day I saw Rita.|I saw Rita the other day.'),
  ]),
]);

final unitTensesTogether = Unit('Os tempos juntos', 'One verb, five tenses: now, before, used to, going to',
    '• Look at one verb across time: "falo" (I speak), "estou a falar" (I am speaking), "falei" (I spoke), "falava" (I used to speak), "vou falar" (I am going to speak).\n\n'
    '• Choose "falei" for something finished: "Falei com ela ontem". Choose "falava" for a habit or a scene in the past: "Antes falávamos muito".\n\n'
    '• For the future, everyday Portuguese uses "ir" + infinitive: "Vou falar com o chefe". The form "falarei" is mostly written.\n\n'
    '• In Portugal the imperfect is also a polite way of asking: "Queria um café", "Podia ajudar-me?".\n\n'
    '• The words around the verb help: "ontem", "já" point to "falei"; "antes", "dantes", "sempre" often point to "falava"; "amanhã", "logo" point to "vou falar".',
    const Color(0xFF0F8A5F), const Color(0xFF096343), [
  Lesson('u49l1', 'Falar', [
    v('falo', 'I speak|I talk'), v('estou a falar', 'I am speaking|I am talking'), v('falei', 'i spoke|i talked'),
    v('falava', 'I used to speak|I used to talk|I was speaking|he used to speak|she used to speak'), v('vou falar', 'I am going to speak|I will speak|I am going to talk'),
  ], [
    s('Falo com ela todos os dias.|Eu falo com ela todos os dias.', 'I speak to her every day.|I talk to her every day.|I speak with her every day.|I talk with her every day.'),
    s('Estou a falar a sério.|Eu estou a falar a sério.', 'I am being serious.|I\'m being serious.|I am serious.|I\'m serious.'),
    s('Falei com ela ontem.|Eu falei com ela ontem.', 'I spoke to her yesterday.|I talked to her yesterday.|I spoke with her yesterday.|I talked with her yesterday.'),
    s('Antes falávamos muito.|Antes, falávamos muito.', 'We used to talk a lot.|Before, we used to talk a lot.|We used to talk a lot before.'),
    s('Vou falar com o chefe amanhã.|Eu vou falar com o chefe amanhã.', 'I am going to speak to the boss tomorrow.|I\'m going to speak to the boss tomorrow.|I am going to talk to the boss tomorrow.|I\'m going to talk to the boss tomorrow.|I will speak to the boss tomorrow.|I will talk to the boss tomorrow.'),
  ]),
  Lesson('u49l2', 'Fazer', [
    v('faço', 'I do|I make'), v('estou a fazer', 'I am doing|I am making'), v('fiz', 'i did|i made'),
    v('fazia', 'I used to do|I was doing|I used to make|he used to do|she used to do'), v('vou fazer', 'I am going to do|I will do|I am going to make'),
  ], [
    s('Faço a cama de manhã.|Eu faço a cama de manhã.', 'I make the bed in the morning.|I make my bed in the morning.'),
    s('Estou a fazer o jantar.|Eu estou a fazer o jantar.', 'I am making dinner.|I\'m making dinner.|I am cooking dinner.|I\'m cooking dinner.'),
    s('Já fiz o almoço.|Eu já fiz o almoço.', 'I have already made lunch.|I\'ve already made lunch.|I already made lunch.'),
    s('O que fazias antes?|O que é que fazias antes?', 'What did you use to do before?|What did you do before?|What were you doing before?'),
    s('Vou fazer compras.|Eu vou fazer compras.', 'I am going shopping.|I\'m going shopping.|I am going to do the shopping.|I am going to do some shopping.'),
  ]),
  Lesson('u49l3', 'Ter', [
    v('tenho', 'I have'), v('tenho de', 'I have to|I must'), v('tive', 'i had'), v('tinha', 'I used to have|I had|he used to have|she used to have|he had|she had'), v('vou ter', 'I am going to have|I will have'),
  ], [
    s('Hoje não tenho tempo.|Não tenho tempo hoje.', 'I do not have time today.|I don\'t have time today.|Today I don\'t have time.'),
    s('Tenho de sair.|Eu tenho de sair.', 'I have to leave.|I have to go out.|I must leave.|I must go out.'),
    s('Tive um problema com o carro.|Eu tive um problema com o carro.', 'I had a problem with the car.|I had a problem with my car.'),
    s('Tinha fome e comi tudo.|Eu tinha fome e comi tudo.', 'I was hungry and I ate everything.|I was hungry and ate everything.'),
    s('Vou ter saudades tuas.|Eu vou ter saudades tuas.', 'I am going to miss you.|I\'m going to miss you.|I will miss you.|I\'ll miss you.'),
  ]),
  Lesson('u49l4', 'Comer', [
    v('como', 'I eat'), v('estou a comer', 'i am eating|i\'m eating'), v('comi', 'i ate'),
    v('comia', 'I used to eat|I was eating|he used to eat|she used to eat'), v('vou comer', 'I am going to eat|I will eat'),
  ], [
    s('Como fruta todos os dias.|Eu como fruta todos os dias.', 'I eat fruit every day.'),
    s('Estou a comer uma maçã.|Eu estou a comer uma maçã.', 'I am eating an apple.|I\'m eating an apple.'),
    s('Comi peixe ao almoço.|Eu comi peixe ao almoço.', 'I ate fish for lunch.|I had fish for lunch.|I ate fish at lunch.'),
    s('Em criança comia muitos doces.|Em criança, comia muitos doces.', 'As a child I used to eat a lot of sweets.|As a child I ate a lot of sweets.|As a child, I used to eat a lot of sweets.|As a child I used to eat a lot of candy.'),
    s('Hoje vou comer fora.|Vou comer fora hoje.', 'I am going to eat out today.|I\'m going to eat out today.|Today I am going to eat out.|I will eat out today.'),
  ]),
  Lesson('u49l5', 'Dizer', [
    v('digo', 'I say|I tell'), v('estou a dizer', 'I am saying|I am telling'), v('disse', 'he said|she said|i said'),
    v('dizia', 'I used to say|he used to say|she used to say|I was saying'), v('vou dizer', 'I am going to say|I will say|I am going to tell'),
  ], [
    s('Digo-te amanhã.|Eu digo-te amanhã.', 'I will tell you tomorrow.|I\'ll tell you tomorrow.'),
    s('O que estás a dizer?|O que é que estás a dizer?', 'What are you saying?'),
    s('Ele disse que não.|Disse que não.', 'He said no.'),
    s('A minha avó dizia isso.', 'My grandmother used to say that.|My grandma used to say that.|My grandmother said that.'),
    s('Vou dizer a verdade.|Eu vou dizer a verdade.', 'I am going to tell the truth.|I\'m going to tell the truth.|I will tell the truth.'),
  ]),
]);

final unitHadDone = Unit('Já tinha feito, tenho feito', 'What had happened before, and lately',
    '• "Tinha" + participle is the past before the past: "Quando cheguei, ela já tinha saído" (when I arrived, she had already left).\n\n'
    '• "Tenho" + participle is for something repeated lately: "Tenho dormido mal" (I have been sleeping badly). For "I have eaten" use the simple past: "Já comi".\n\n'
    '• Regular participles end in -ado or -ido: falado, comido, saído. Common irregular ones: feito, dito, visto, escrito, aberto, posto, vindo.\n\n'
    '• After "ter" the participle never changes: "ela tinha saído". After "estar" it agrees like an adjective: "a porta está aberta".\n\n'
    '• "O que tens feito?" is a friendly way to ask what someone has been up to.',
    const Color(0xFF9B2F6B), const Color(0xFF6F1F4B), [
  Lesson('u50l1', 'Feito, dito, visto', [
    v('feito', 'done|made'), v('dito', 'said'), v('visto', 'seen'), v('escrito', 'written'), v('aberto', 'open|opened'),
  ], [
    s('Está feito!', 'It is done!|It\'s done!|Done!'),
    s('Já está tudo dito.', 'Everything has already been said.|Everything has been said.|It has all been said.'),
    s('Este filme deve ser visto no cinema.', 'This film must be seen at the cinema.|This film should be seen at the cinema.|This movie should be seen in the cinema.|This film should be seen in the cinema.'),
    s('O livro está escrito em português.', 'The book is written in Portuguese.'),
    s('O museu está aberto.', 'The museum is open.'),
  ]),
  Lesson('u50l2', 'Tinha feito', [
    v('tinha feito', 'I had done|I had made|he had done|she had done'), v('tinha visto', 'I had seen|he had seen|she had seen'), v('tinha ido', 'I had gone|I had been|he had gone|she had gone'),
    v('tinha saído', 'he had left|she had left|I had left|he had gone out|she had gone out'), v('tinha comido', 'I had eaten|he had eaten|she had eaten'),
  ], [
    s('Quando cheguei, ela já tinha saído.', 'When I arrived, she had already left.|When I got there, she had already left.|When I arrived she had already left.'),
    s('Já tinha visto esse filme.|Eu já tinha visto esse filme.', 'I had already seen that film.|I had already seen that movie.|I\'d already seen that film.'),
    s('Nunca tinha ido a Portugal.|Eu nunca tinha ido a Portugal.', 'I had never been to Portugal.|I\'d never been to Portugal.|I had never gone to Portugal.'),
    s('Não tinha feito nada de mal.|Eu não tinha feito nada de mal.', 'I had not done anything wrong.|I hadn\'t done anything wrong.|I had done nothing wrong.'),
    s('Já tínhamos comido.|Nós já tínhamos comido.', 'We had already eaten.|We\'d already eaten.'),
  ]),
  Lesson('u50l3', 'O que tens feito?', [
    v('tenho andado', 'I have been (lately)|I have been'), v('tenho dormido', 'I have been sleeping'), v('tenho pensado', 'I have been thinking'),
    v('tens feito', 'you have been doing|you have been up to'), v('temos falado', 'we have been talking|we have been speaking'),
  ], [
    s('Tenho andado cansado.|Tenho andado cansada.', 'I have been tired lately.|I\'ve been tired lately.|I have been tired.|I\'ve been tired.'),
    s('Não tenho dormido bem.|Eu não tenho dormido bem.', 'I have not been sleeping well.|I haven\'t been sleeping well.'),
    s('Tenho pensado em ti.|Eu tenho pensado em ti.', 'I have been thinking about you.|I\'ve been thinking about you.|I have been thinking of you.|I\'ve been thinking of you.'),
    s('O que tens feito?|O que é que tens feito?', 'What have you been doing?|What have you been up to?'),
    s('Temos falado muito.|Nós temos falado muito.', 'We have been talking a lot.|We\'ve been talking a lot.'),
  ]),
  Lesson('u50l4', 'Antes, depois, quando', [
    v('antes', 'before'), v('depois', 'afterwards|after|then|later'), v('quando', 'when'), v('assim que', 'as soon as'), v('por fim', 'finally|at last'),
  ], [
    s('Antes de sair, fechei a janela.', 'Before leaving, I closed the window.|Before I left, I closed the window.|Before going out, I closed the window.'),
    s('Depois do jantar, fomos passear.', 'After dinner, we went for a walk.|After dinner we went for a walk.'),
    s('Quando acordei, já era tarde.', 'When I woke up, it was already late.|When I woke up it was already late.'),
    s('Liguei assim que cheguei.|Eu liguei assim que cheguei.', 'I called as soon as I arrived.|I phoned as soon as I arrived.'),
    s('Por fim, encontrámos o hotel.|Por fim encontrámos o hotel.', 'Finally, we found the hotel.|Finally we found the hotel.|At last we found the hotel.|In the end we found the hotel.'),
  ]),
]);

/// Glosses for the words that first appear in these units.
const Map<String, String> hintsH = {
  'sê': 'be (tu, command)',
  'abril': 'April',
  'abro': 'I open',
  'acabam': 'they end',
  'acabei': 'I finished',
  'almoçamos': 'we have lunch',
  'amigas': 'friends (f)',
  'andado': 'walked / been (lately)',
  'aonde': 'where to',
  'bebes': 'you drink',
  'bebo': 'I drink',
  'braga': 'Braga',
  'brincar': 'to play / to joke',
  'cadeira': 'chair',
  'cadeiras': 'chairs',
  'carnaval': 'Carnival',
  'catorze': 'fourteen',
  'chaves': 'keys',
  'comeste': 'you ate',
  'comia': 'I used to eat / I was eating',
  'comido': 'eaten',
  'compras': 'shopping / you buy',
  'deve': 'must / should',
  'dezanove': 'nineteen',
  'dezasseis': 'sixteen',
  'dezassete': 'seventeen',
  'dezoito': 'eighteen',
  'digo': 'I say / I tell',
  'disseste': 'you said',
  'dizia': 'I used to say / he used to say',
  'doente': 'ill / sick',
  'dormido': 'slept',
  'dou': 'I give',
  'doze': 'twelve',
  'encontro': 'meeting / date / I find',
  'encontrámos': 'we found / we met',
  'escrevo': 'I write',
  'estudante': 'student',
  'falado': 'spoken',
  'falamos': 'we speak / we talk',
  'falávamos': 'we used to talk',
  'fazes': 'you do / you make',
  'fazias': 'you used to do',
  'faço': 'I do / I make',
  'fechei': 'I closed',
  'fevereiro': 'February',
  'fez': 'he did / he made',
  'fiambre': 'ham',
  'futebol': 'football',
  'galinha': 'hen / chicken',
  'guarda-chuva': 'umbrella',
  'ido': 'gone / been',
  'jornal': 'newspaper',
  'julho': 'July',
  'maio': 'May',
  'meio-dia': 'noon',
  'mensagens': 'messages',
  'metros': 'metres',
  'milhão': 'million',
  'moras': 'you live',
  'mulher': 'woman',
  'mãozinha': 'little hand / helping hand',
  'nadam': 'they swim',
  'novembro': 'November',
  'noventa': 'ninety',
  'oitenta': 'eighty',
  'onze': 'eleven',
  'outubro': 'October',
  'ovelha': 'sheep',
  'ovelhas': 'sheep (pl)',
  'ovos': 'eggs',
  'pato': 'duck',
  'patos': 'ducks',
  'pensado': 'thought',
  'pergunta': 'question',
  'porco': 'pig',
  'pude': 'I could',
  'pus': 'I put (past)',
  'põem': 'they put / they lay',
  'quinhentos': 'five hundred',
  'quis': 'I wanted / he wanted',
  'resposta': 'answer',
  'saio': 'I leave / I go out',
  'sais': 'you leave / you go out',
  'saiu': 'he left / she left',
  'saída': 'exit',
  'saído': 'left / gone out',
  'saíram': 'they left',
  'sei': 'I know',
  'sessenta': 'sixty',
  'setembro': 'September',
  'somos': 'we are',
  'soube': 'I found out / I knew',
  'supermercado': 'supermarket',
  'tivemos': 'we had',
  'treze': 'thirteen',
  'tuas': 'your (f pl)',
  'têm': 'they have',
  'tínhamos': 'we had',
  'vaca': 'cow',
  'veio': 'he came / she came',
  'venho': 'I come',
  'verdade': 'truth',
  'vim': 'I came',
  'évora': 'Évora',
};
