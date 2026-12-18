import 'package:flutter/material.dart';
import '../models.dart';
import 'builders.dart';

final List<Unit> unitsB = [
  Unit('Serviços', 'Post office, bank, documents and phone',
      '• At the post office ("os correios") say "Queria enviar esta carta para..." and give "a morada" (address) and "o código postal".\n\n'
      '• At the ATM ("o multibanco") you "levantar dinheiro" (withdraw cash). "Multibanco" is also the name of the national payment network.\n\n'
      '• Offices often use a ticket machine: "Tire uma senha" (take a number) and wait for your number.\n\n'
      '• Your tax number is "o NIF" and your ID card is "o Cartão de Cidadão".\n\n'
      '• Phone: "Vou ligar-te" (I will call you) is the standard order; the colloquial "Vou-te ligar" puts the pronoun before the verb group. "Liga-me!" (call me!) puts it after.',
      const Color(0xFF5F7A8C), const Color(0xFF455C6B), [
    Lesson('u14l1', 'Correios', [
      v('os correios', 'the post office|post office', '📮'), v('a carta', 'the letter|letter', '✉️'), v('o selo', 'the stamp|stamp'),
      v('a encomenda', 'the parcel|parcel|the package|package', '📦'), v('a morada', 'the address|address', '🏠'),
    ], [
      s('Queria enviar esta carta para Londres.', 'I would like to send this letter to London.|I\'d like to send this letter to London.'),
      s('Quanto custa o selo?', 'How much does the stamp cost?|How much is the stamp?'),
      s('A encomenda chega amanhã.', 'The parcel arrives tomorrow.|The parcel is arriving tomorrow.|The package arrives tomorrow.'),
      s('Qual é a tua morada?', 'What is your address?|What\'s your address?'),
    ]),
    Lesson('u14l2', 'No banco', [
      v('o multibanco', 'the ATM|ATM|the cash machine|cash machine', '🏧'), v('levantar', 'to withdraw', '💵'), v('a transferência', 'the transfer|transfer'),
      v('a conta bancária', 'the bank account|bank account', '🏦'), v('o saldo', 'the balance|balance'),
    ], [
      s('Queria abrir uma conta.', 'I would like to open an account.|I\'d like to open an account.'),
      s('Quero levantar cem euros.|Queria levantar cem euros.|Eu quero levantar cem euros.', 'I want to withdraw one hundred euros.|I want to take out one hundred euros.|I would like to withdraw one hundred euros.|I\'d like to withdraw one hundred euros.'),
      s('O multibanco não funciona.', 'The ATM does not work.|The ATM is not working.|The cash machine is not working.|The ATM doesn\'t work.|The ATM isn\'t working.|The cash machine isn\'t working.'),
      s('Qual é o meu saldo?', 'What is my balance?|What\'s my balance?'),
    ]),
    Lesson('u14l3', 'Documentos', [
      v('o cartão de cidadão', 'the citizen card|citizen card|the ID card|ID card', '🪪'), v('a assinatura', 'the signature|signature', '✍️'),
      v('o formulário', 'the form|form', '📋'), v('a senha', 'the ticket number|ticket number|the number', '🔢'), v('o documento', 'the document|document', '📄'),
    ], [
      s('Tire uma senha, por favor.', 'Take a number, please.|Take a ticket, please.'),
      s('Preciso do meu cartão de cidadão.|Eu preciso do meu cartão de cidadão.', 'I need my citizen card.|I need my ID card.'),
      s('Preencha o formulário, por favor.', 'Fill in the form, please.|Fill out the form, please.'),
      s('A assinatura é aqui.', 'The signature goes here.|The signature is here.'),
    ]),
    Lesson('u14l4', 'Telemóvel e internet', [
      v('o carregador', 'the charger|charger', '🔌'), v('a bateria', 'the battery|battery', '🔋'), v('a internet', 'the internet|internet', '🌐'),
      v('a palavra-passe', 'the password|password', '🔑'), v('a chamada', 'the call|call|the phone call', '📞'),
    ], [
      s('O meu telemóvel está sem bateria.', 'My phone is out of battery.|My phone has no battery.|My mobile phone has no battery.'),
      s('Qual é a palavra-passe da internet?', 'What is the internet password?|What is the password for the internet?|What\'s the internet password?|What\'s the password for the internet?'),
      s('Vou ligar-te mais tarde.|Vou-te ligar mais tarde.|Eu vou ligar-te mais tarde.', 'I will call you later.|I am going to call you later.|I\'ll call you later.|I\'m going to call you later.'),
      s('Dá-me o teu número, por favor.', 'Give me your number, please.'),
    ]),
  ]),
  Unit('Sentimentos e opiniões', 'Say how you feel and what you think',
      '• "Estar" is for feelings that change: "Estou feliz" (today). "Ser" is for personality: "Sou calmo".\n\n'
      '• Many feelings use "ter": "Tenho fome", "Tenho sede", "Tenho sono", "Tenho medo", "Tenho pressa", "Tenho frio/calor".\n\n'
      '• Opinions: "Acho que..." (I think that...), "Concordo" (I agree), "Tens razão" (you are right), "Na minha opinião..." (in my opinion).\n\n'
      '• Likes: "gosto de", "adoro" (I love), "detesto" (I hate), "prefiro" (I prefer). After "gostar" you need "de": "Gosto de música".\n\n'
      '• "Giro" is a very pt-PT word for cute / nice / fun: "Que giro!"',
      const Color(0xFF2C4A9A), const Color(0xFF1F3470), [
    Lesson('u15l1', 'Estados', [
      v('feliz', 'happy', '😊'), v('triste', 'sad', '😢'), v('cansado', 'tired', '😴'), v('zangado', 'angry|mad', '😠'), v('nervoso', 'nervous', '😬'),
    ], [
      s('Hoje estou feliz.|Estou feliz hoje.|Eu estou feliz hoje.', 'Today I am happy.|I am happy today.|Today I\'m happy.|I\'m happy today.'),
      s('Ela está triste porque está a chover.|Ela está triste porque chove.', 'She is sad because it is raining.|She\'s sad because it is raining.'),
      s('Estás cansado?|Estás cansada?|Tu estás cansado?|Tu estás cansada?', 'Are you tired?'),
      s('O Tiago está nervoso por causa do exame.|O Tiago está nervoso com o exame.', 'Tiago is nervous because of the exam.|Tiago is nervous about the exam.'),
    ]),
    Lesson('u15l2', 'Ter fome, ter sede', [
      v('ter fome', 'to be hungry', '🍽️'), v('ter sede', 'to be thirsty', '🥤'), v('ter sono', 'to be sleepy', '🥱'),
      v('ter medo', 'to be afraid|to be scared', '😨'), v('ter pressa', 'to be in a hurry', '🏃'),
    ], [
      s('Tenho muita sede.|Eu tenho muita sede.', 'I am very thirsty.|I\'m very thirsty.'),
      s('Tens sono?|Tu tens sono?', 'Are you sleepy?|Do you feel sleepy?'),
      s('A Bolacha tem fome.', 'Bolacha is hungry.'),
      s('Não tenho medo.|Eu não tenho medo.', 'I am not afraid.|I am not scared.|I\'m not afraid.|I\'m not scared.'),
    ]),
    Lesson('u15l3', 'Gostos', [
      v('gostar de', 'to like', '👍'), v('adorar', 'to love', '❤️'), v('detestar', 'to hate', '👎'), v('preferir', 'to prefer'), v('achar', 'to think'),
    ], [
      s('Adoro pastéis de nata.|Eu adoro pastéis de nata.', 'I love custard tarts.'),
      s('Detesto acordar cedo.|Eu detesto acordar cedo.', 'I hate waking up early.|I hate getting up early.'),
      s('Prefiro o chá ao café.|Eu prefiro chá a café.', 'I prefer tea to coffee.'),
      s('Acho que o fado é lindo.', 'I think fado is beautiful.|I think that fado is beautiful.'),
    ]),
    Lesson('u15l4', 'Opiniões', [
      v('concordar', 'to agree', '✅'), v('ter razão', 'to be right', '💯'), v('interessante', 'interesting', '🧐'),
      v('aborrecido', 'boring', '🥱'), v('giro', 'cute|nice|fun|cool'),
    ], [
      s('Concordo contigo.|Eu concordo contigo.', 'I agree with you.'),
      s('Tens razão!|Tu tens razão!', 'You are right!|You\'re right!'),
      s('Este livro é aborrecido.', 'This book is boring.'),
      s('A ideia é interessante.', 'The idea is interesting.'),
    ]),
  ]),
  Unit('Natureza e animais', 'Animals, seasons, months and landscapes',
      '• Seasons: "a primavera, o verão, o outono, o inverno". Use "em" + article: "no verão", "no inverno".\n\n'
      '• Weather in pt-PT: "Está sol", "Está frio", "Está a chover", "Faz calor" (hot), "Há nevoeiro" (fog). Not "tá".\n\n'
      '• Months are not capitalised: "janeiro", "março", "agosto". Say "em março" (in March).\n\n'
      '• Animals have gender: "o gato / a gata", "o cão / a cadela". Add "-inho / -inha" to make things small and cute: "gatinho", "casinha".\n\n'
      '• Say "o cão" (dog) with the nasal ão: the mouth moves from "a" to "u" through the nose.',
      const Color(0xFF8A8F1E), const Color(0xFF666A12), [
    Lesson('u16l1', 'Animais domésticos', [
      v('o gato', 'the cat|cat', '🐱'), v('o cão', 'the dog|dog', '🐶'), v('o pássaro', 'the bird|bird', '🐦'),
      v('o coelho', 'the rabbit|rabbit', '🐰'), v('o cavalo', 'the horse|horse', '🐴'),
    ], [
      s('O gato dorme no sofá.|O gato está a dormir no sofá.', 'The cat sleeps on the sofa.|The cat is sleeping on the sofa.|The cat is sleeping on the couch.'),
      s('O cão gosta de passear.', 'The dog likes to go for walks.|The dog likes walking.|The dog likes to walk.'),
      s('A Bolacha é uma gata preta.', 'Bolacha is a black cat.'),
      s('O pássaro canta de manhã.', 'The bird sings in the morning.'),
    ]),
    Lesson('u16l2', 'Animais de Portugal', [
      v('a sardinha', 'the sardine|sardine', '🐟'), v('o galo', 'the rooster|rooster', '🐓'), v('a cegonha', 'the stork|stork'),
      v('o lobo', 'the wolf|wolf', '🐺'), v('o golfinho', 'the dolphin|dolphin', '🐬'),
    ], [
      s('O galo de Barcelos é um símbolo de Portugal.', 'The Barcelos rooster is a symbol of Portugal.'),
      s('As cegonhas fazem ninhos nas torres.', 'The storks make nests on the towers.|Storks build nests on towers.'),
      s('Há golfinhos no rio Sado.', 'There are dolphins in the Sado river.|There are dolphins in the river Sado.'),
      s('O lobo vive na serra.', 'The wolf lives in the mountains.|The wolf lives in the mountain range.'),
    ]),
    Lesson('u16l3', 'As estações', [
      v('a primavera', 'the spring|spring', '🌸'), v('o verão', 'the summer|summer', '☀️'), v('o outono', 'the autumn|autumn|the fall|fall', '🍂'),
      v('o inverno', 'the winter|winter', '❄️'), v('o ano', 'the year|year', '🗓️'),
    ], [
      s('No verão faz muito calor.', 'In summer it is very hot.|In the summer it is very hot.'),
      s('No inverno chove muito.', 'In winter it rains a lot.|In the winter it rains a lot.'),
      s('O outono é a minha estação favorita.', 'Autumn is my favourite season.|Autumn is my favorite season.|Fall is my favorite season.'),
      s('A primavera começa em março.', 'Spring begins in March.|Spring starts in March.'),
    ]),
    Lesson('u16l4', 'Os meses', [
      v('janeiro', 'January', '🗓️'), v('março', 'March'), v('junho', 'June'), v('agosto', 'August'), v('dezembro', 'December', '🎄'),
    ], [
      s('O meu aniversário é em março.', 'My birthday is in March.'),
      s('Em agosto vou de férias.', 'In August I am going on holiday.|In August I go on holiday.|In August I am going on vacation.|In August I\'m going on holiday.|In August I\'m going on vacation.'),
      s('O Natal é em dezembro.|Em dezembro é Natal.', 'Christmas is in December.|In December it is Christmas.'),
      s('Janeiro é o primeiro mês do ano.', 'January is the first month of the year.'),
    ]),
    Lesson('u16l5', 'Paisagem', [
      v('a montanha', 'the mountain|mountain', '⛰️'), v('o rio', 'the river|river', '🏞️'), v('a floresta', 'the forest|forest', '🌲'),
      v('a flor', 'the flower|flower', '🌸'), v('a árvore', 'the tree|tree', '🌳'),
    ], [
      s('O rio Tejo passa por Lisboa.', 'The Tagus river flows through Lisbon.|The river Tagus flows through Lisbon.|The Tagus river passes through Lisbon.'),
      s('A Serra da Estrela tem neve no inverno.', 'The Serra da Estrela has snow in winter.|The Serra da Estrela has snow in the winter.'),
      s('As flores são lindas na primavera.', 'The flowers are lovely in spring.|The flowers are beautiful in spring.'),
      s('Gosto de passear na floresta.|Eu gosto de passear na floresta.', 'I like to walk in the forest.|I like walking in the forest.'),
    ]),
  ]),
  Unit('Pretérito perfeito', 'Talk about what already happened',
      '• Past tense endings -AR verbs: falei, falaste, falou, falámos, falaram. -ER: comi, comeste, comeu, comemos, comeram. -IR: parti, partiste, partiu, partimos, partiram.\n\n'
      '• In pt-PT "nós" with -ar verbs has an accent to tell it from the present: "falámos" (we spoke) vs "falamos" (we speak).\n\n'
      '• Irregular, very common: ser/ir → fui, foste, foi, fomos, foram. fazer → fiz, fizeste, fez. ter → tive. estar → estive. ver → vi.\n\n'
      '• Time words: "ontem" (yesterday), "ontem à noite", "na semana passada", "no ano passado", "há dois dias" (two days ago).\n\n'
      '• Clitics: "Vi-o ontem" (I saw him yesterday). Never "Eu o vi".',
      const Color(0xFF00A3C4), const Color(0xFF007A94), [
    Lesson('u17l1', 'Verbos em -ar', [
      v('ontem', 'yesterday', '📅'), v('falei', 'i spoke|i talked'), v('comprei', 'i bought', '🛍️'),
      v('chegou', 'he arrived|she arrived|it arrived|you arrived', '🛬'), v('jantámos', 'we had dinner|we ate dinner', '🍝'),
    ], [
      s('Ontem falei com a minha avó.', 'Yesterday I spoke with my grandmother.|Yesterday I talked to my grandma.|Yesterday I spoke to my grandmother.'),
      s('Comprei um bilhete de comboio.', 'I bought a train ticket.'),
      s('O Tiago chegou tarde.', 'Tiago arrived late.'),
      s('Jantámos num restaurante.', 'We had dinner at a restaurant.|We had dinner in a restaurant.|We ate dinner at a restaurant.'),
    ]),
    Lesson('u17l2', 'Verbos em -er e -ir', [
      v('comi', 'i ate', '🍽️'), v('bebeste', 'you drank'), v('escreveu', 'he wrote|she wrote|it wrote', '✏️'),
      v('abri', 'i opened', '🚪'), v('partiram', 'they left|they departed|they broke'),
    ], [
      s('Comi um pastel de nata.|Eu comi um pastel de nata.', 'I ate a custard tart.'),
      s('Bebeste o café todo?|Bebeste todo o café?', 'Did you drink all the coffee?|Did you drink the whole coffee?'),
      s('Ela escreveu uma carta à avó.', 'She wrote a letter to her grandmother.|She wrote her grandmother a letter.|She wrote a letter to her grandma.'),
      s('Eles partiram cedo.', 'They left early.|They departed early.'),
    ]),
    Lesson('u17l3', 'Fui, foste, foi', [
      v('fui', 'i went|i was'), v('foste', 'you went|you were'), v('foi', 'he went|she went|he was|she was|it was'),
      v('fomos', 'we went|we were'), v('foram', 'they went|they were'),
    ], [
      s('Ontem fui ao mercado.', 'Yesterday I went to the market.'),
      s('Foste à praia no sábado?|Tu foste à praia no sábado?', 'Did you go to the beach on Saturday?|Did you go to the beach on Saturday?'),
      s('O jantar foi ótimo.', 'The dinner was great.|The dinner was excellent.'),
      s('Fomos a pé até ao castelo.', 'We walked to the castle.|We went to the castle on foot.|We walked up to the castle.'),
    ]),
    Lesson('u17l4', 'Fiz, tive, estive, vi', [
      v('fiz', 'i did|i made'), v('tive', 'i had'), v('estive', 'i was|i have been|i stayed'), v('vi', 'i saw'), v('disse', 'he said|she said|i said', '💬'),
    ], [
      s('O que fizeste ontem?', 'What did you do yesterday?'),
      s('Tive um dia muito longo.|Eu tive um dia muito longo.', 'I had a very long day.'),
      s('Estivemos em Lisboa uma semana.|Ficámos em Lisboa uma semana.', 'We were in Lisbon for a week.|We stayed in Lisbon for a week.|We were in Lisbon a week.'),
      s('Vi o Tiago no elétrico.|Eu vi o Tiago no elétrico.', 'I saw Tiago on the tram.'),
    ]),
    Lesson('u17l5', 'Quando foi?', [
      v('ontem à noite', 'last night|yesterday evening', '🌙'), v('na semana passada', 'last week', '📆'), v('há dois dias', 'two days ago'),
      v('no ano passado', 'last year'), v('agora', 'now', '⏱️'),
    ], [
      s('Na semana passada fui ao Porto.', 'Last week I went to Porto.'),
      s('Há dois dias choveu muito.', 'Two days ago it rained a lot.|It rained a lot two days ago.'),
      s('No ano passado estivemos nos Açores.', 'Last year we were in the Azores.|Last year we stayed in the Azores.'),
      s('Ontem à noite dormi muito bem.', 'Last night I slept very well.'),
    ]),
  ]),
  Unit('Planos e futuro', 'Make plans, invite people and dream',
      '• The everyday future is "ir + infinitivo": "Vou comer" (I am going to eat), "Vais ao cinema?" (Are you going to the cinema?), "Vai chover" (It will rain).\n\n'
      '• Pronouns usually go after the infinitive: "Vou ligar-te". Before the whole group ("Vou-te ligar") is colloquial but very common.\n\n'
      '• Time words: "amanhã", "depois", "esta noite", "para a semana" (next week), "no próximo mês" (next month).\n\n'
      '• Invitations: "Queres ir...?", "Vamos...!", "Podemos combinar..." (we can arrange). To decline kindly: "Gostava de ir, mas não posso."\n\n'
      '• "Vamos" + infinitive also means "let us...": "Vamos jantar!"',
      const Color(0xFF673AB7), const Color(0xFF4A2A85), [
    Lesson('u18l1', 'Ir + infinitivo', [
      v('vou ligar', 'i am going to call|i will call', '📞'), v('vais estudar', 'you are going to study|you will study', '📚'),
      v('vai chover', 'it is going to rain|it will rain', '🌧️'), v('vamos viajar', 'we are going to travel|we will travel', '🧳'), v('vão chegar', 'they are going to arrive|they will arrive'),
    ], [
      s('Amanhã vou trabalhar.|Amanhã eu vou trabalhar.', 'Tomorrow I am going to work.|Tomorrow I will work.|Tomorrow I am working.|Tomorrow I\'m going to work.|Tomorrow I\'ll work.|Tomorrow I\'m working.'),
      s('Vais ao cinema esta noite?|Tu vais ao cinema esta noite?', 'Are you going to the cinema tonight?|Are you going to the movies tonight?'),
      s('Vamos jantar fora.', 'We are going to eat out.|We are going out for dinner.|Let us eat out.|We\'re going to eat out.|We\'re going out for dinner.|Let\'s eat out.'),
      s('Vai chover no domingo.', 'It is going to rain on Sunday.|It will rain on Sunday.|It\'s going to rain on Sunday.'),
    ]),
    Lesson('u18l2', 'Quando?', [
      v('amanhã', 'tomorrow', '📅'), v('depois', 'afterwards|later|after'), v('esta noite', 'tonight|this evening', '🌃'),
      v('para a semana', 'next week', '🗓️'), v('no próximo mês', 'next month'),
    ], [
      s('Para a semana vou ao Porto.', 'Next week I am going to Porto.|Next week I am going to Oporto.|Next week I\'m going to Porto.|Next week I\'m going to Oporto.'),
      s('Depois do jantar vamos passear.', 'After dinner we are going for a walk.|After dinner we will go for a walk.|After dinner we\'ll go for a walk.'),
      s('Esta noite fico em casa.', 'Tonight I am staying at home.|Tonight I am staying home.|Tonight I stay at home.|Tonight I\'m staying at home.|Tonight I\'m staying home.'),
      s('No próximo mês tenho férias.|No próximo mês vou ter férias.', 'Next month I have holidays.|Next month I am on holiday.|Next month I have a vacation.|Next month I am going to have holidays.|Next month I will be on holiday.|Next month I\'m on holiday.|Next month I\'m going to have holidays.|Next month I\'ll be on holiday.'),
    ]),
    Lesson('u18l3', 'Convites', [
      v('o cinema', 'the cinema|cinema|the movies', '🎬'), v('a festa', 'the party|party', '🎉'), v('convidar', 'to invite', '💌'),
      v('combinar', 'to arrange|to agree on|to plan'), v('o convite', 'the invitation|invitation'),
    ], [
      s('Queres ir ao cinema comigo?|Tu queres ir ao cinema comigo?', 'Do you want to go to the cinema with me?|Do you want to go to the movies with me?'),
      s('Vou dar uma festa no sábado.|Eu vou dar uma festa no sábado.', 'I am going to throw a party on Saturday.|I am going to have a party on Saturday.|I\'m going to throw a party on Saturday.|I\'m going to have a party on Saturday.'),
      s('Podemos combinar para as oito.', 'We can arrange it for eight.|We can meet at eight.'),
      s('Gostava de ir, mas não posso.', 'I would like to go, but I cannot.|I would love to go, but I cannot.|I would like to go, but I can\'t.|I\'d like to go, but I can\'t.|I\'d love to go, but I can\'t.'),
    ]),
    Lesson('u18l4', 'Sonhos', [
      v('o futuro', 'the future|future', '🔮'), v('o sonho', 'the dream|dream', '💭'), v('aprender', 'to learn', '📚'),
      v('viajar', 'to travel', '✈️'), v('ficar', 'to stay|to remain'),
    ], [
      s('Quero aprender a cozinhar.|Eu quero aprender a cozinhar.', 'I want to learn to cook.|I want to learn how to cook.'),
      s('No futuro vou viver no Porto.', 'In the future I am going to live in Porto.|In the future I will live in Porto.|In the future I\'m going to live in Porto.|In the future I\'ll live in Porto.'),
      s('O meu sonho é viajar pelo mundo.', 'My dream is to travel around the world.|My dream is to travel the world.'),
      s('Vou ser professora.|Vou ser professor.|Eu vou ser professora.|Eu vou ser professor.', 'I am going to be a teacher.|I will be a teacher.|I\'m going to be a teacher.|I\'ll be a teacher.'),
    ]),
  ]),
  Unit('Cultura portuguesa', 'Santos Populares, fado, football and food',
      '• In June Portugal celebrates the "Santos Populares": Santo António (13 June, Lisbon), São João (23-24 June, Porto) and São Pedro. People eat "sardinhas assadas", dance at "arraiais" and give "manjericos".\n\n'
      '• "Fado" means fate. The mood is "saudade", a deep nostalgia with no exact English word. It is sung with the "guitarra portuguesa" and listed by UNESCO.\n\n'
      '• Football is "o futebol". The big clubs are Benfica, Sporting and FC Porto. A goal is "um golo" (not "gol"), a fan is "um adepto".\n\n'
      '• Food: "bacalhau" (said to have 365 recipes), "francesinha" (Porto), "bolo-rei" (Christmas), "vinho do Porto".\n\n'
      '• Walls covered in blue-and-white tiles are "azulejos"; the black-and-white mosaic pavement is "a calçada portuguesa".',
      const Color(0xFF1B7A3E), const Color(0xFF0F5A2B), [
    Lesson('u19l1', 'Santos Populares', [
      v('o santo', 'the saint|saint', '⛪'), v('a sardinha assada', 'the grilled sardine|grilled sardine|the roasted sardine', '🐟'), v('o manjerico', 'the basil plant|basil plant|the sweet basil', '🌿'),
      v('o arraial', 'the street party|street party|the festival', '🎪'), v('a marcha', 'the parade|parade|the march', '🎊'),
    ], [
      s('Em junho há festas em Lisboa.', 'In June there are parties in Lisbon.|In June there are festivals in Lisbon.'),
      s('Comemos sardinhas assadas no arraial.', 'We eat grilled sardines at the street party.|We eat grilled sardines at the festival.'),
      s('Santo António é o santo de Lisboa.|O Santo António é o santo de Lisboa.', 'Saint Anthony is the saint of Lisbon.|Saint Anthony is Lisbon\'s saint.'),
      s('Dançamos na rua até de madrugada.', 'We dance in the street until dawn.|We dance in the street until the early hours.'),
    ]),
    Lesson('u19l2', 'Fado', [
      v('a saudade', 'longing|nostalgia|the longing', '💙'), v('a fadista', 'the fado singer|fado singer', '🎤'), v('cantar', 'to sing'),
      v('a voz', 'the voice|voice', '🗣️'), v('o xaile', 'the shawl|shawl', '🧣'),
    ], [
      s('A fadista canta com o coração.', 'The fado singer sings with her heart.|The fado singer sings from the heart.'),
      s('Saudade é uma palavra muito portuguesa.|A saudade é uma palavra muito portuguesa.', 'Saudade is a very Portuguese word.'),
      s('A casa de fados está cheia.', 'The fado house is full.'),
      s('Há silêncio quando a guitarra começa.', 'There is silence when the guitar starts.|There is silence when the guitar begins.|There\'s silence when the guitar starts.|There\'s silence when the guitar begins.'),
    ]),
    Lesson('u19l3', 'Futebol', [
      v('o futebol', 'football|the football|soccer', '⚽'), v('a equipa', 'the team|team', '👥'), v('o golo', 'the goal|goal', '🥅'),
      v('o estádio', 'the stadium|stadium', '🏟️'), v('o adepto', 'the fan|fan|the supporter|supporter', '📣'),
    ], [
      s('O Benfica joga no sábado.', 'Benfica plays on Saturday.|Benfica are playing on Saturday.'),
      s('O estádio está cheio de adeptos.', 'The stadium is full of fans.|The stadium is full of supporters.'),
      s('Eu sou do Sporting.|Sou do Sporting.', 'I support Sporting.|I am a Sporting fan.|I am for Sporting.|I\'m a Sporting fan.|I\'m for Sporting.'),
      s('A equipa marcou um golo.', 'The team scored a goal.'),
    ]),
    Lesson('u19l4', 'Comida portuguesa', [
      v('a francesinha', 'the francesinha|francesinha', '🥪'), v('o vinho do Porto', 'the port wine|port wine|port', '🍷'), v('o azeite', 'the olive oil|olive oil', '🫒'),
      v('o bolo-rei', 'the king cake|king cake|bolo-rei', '👑'), v('as castanhas', 'the chestnuts|chestnuts', '🌰'),
    ], [
      s('A francesinha é do Porto.', 'The francesinha is from Porto.'),
      s('Cozinhamos o bacalhau de mil maneiras.', 'We cook cod in a thousand ways.|We cook salted cod in a thousand ways.'),
      s('O azeite português é muito bom.', 'Portuguese olive oil is very good.'),
      s('No Natal comemos bolo-rei.', 'At Christmas we eat bolo-rei.|At Christmas we eat king cake.|At Christmas we eat King Cake.'),
    ]),
    Lesson('u19l5', 'Arte e azulejos', [
      v('o azulejo', 'the tile|tile|the azulejo|azulejo', '🟦'), v('a calçada', 'the cobbled pavement|cobbled pavement|the pavement|pavement', '⬛'), v('a ponte', 'the bridge|bridge', '🌉'),
      v('a torre', 'the tower|tower', '🗼'), v('o mosteiro', 'the monastery|monastery', '⛪'),
    ], [
      s('Os azulejos são azuis e brancos.', 'The tiles are blue and white.|The azulejos are blue and white.'),
      s('A calçada portuguesa é bonita, mas escorregadia.|A calçada portuguesa é bonita mas escorregadia.', 'The Portuguese pavement is pretty, but slippery.|The Portuguese pavement is beautiful, but slippery.'),
      s('A Torre de Belém fica em Lisboa.', 'The Belém Tower is in Lisbon.|The Tower of Belém is in Lisbon.'),
      s('A Ponte Dom Luís fica no Porto.', 'The Dom Luís Bridge is in Porto.'),
    ]),
  ]),
];
