import 'package:flutter/material.dart';
import '../models.dart';
import 'builders.dart';

// The most common everyday words, one topic per unit. course.dart puts each unit where it belongs on the path.

final unitGroceries = Unit('Comida do dia a dia', 'Cutlery, groceries, vegetables and meat',
    '• "O copo" is a glass, "a chávena" is a cup and "a garrafa" is a bottle.\n\n'
    '• To ask for something at the table: "Passas-me o sal?" (Will you pass me the salt?).\n\n'
    '• "O ovo" has a closed "o", but in the plural "os ovos" it opens.\n\n'
    '• Meat takes "de": "carne de vaca" (beef), "carne de porco" (pork).',
    const Color(0xFFB5651D), const Color(0xFF874A13), [
  Lesson('u52l1', 'À mesa', [
    v('o copo', 'the glass'), v('a garrafa', 'the bottle'), v('a chávena', 'the cup'), v('a faca', 'the knife'), v('o garfo', 'the fork'), v('a colher', 'the spoon'),
  ], [
    s('Quero um copo de água.|Eu quero um copo de água.', 'I want a glass of water.'),
    s('A garrafa está na mesa.', 'The bottle is on the table.'),
    s('Preciso de uma faca.|Eu preciso de uma faca.', 'I need a knife.'),
    s('O garfo e a colher estão na cozinha.', 'The fork and the spoon are in the kitchen.'),
    s('É uma chávena de chá.', 'It is a cup of tea.|It\'s a cup of tea.'),
  ]),
  Lesson('u52l2', 'Na mercearia', [
    v('o ovo', 'the egg'), v('o sal', 'the salt'), v('o açúcar', 'the sugar'), v('a massa', 'the pasta'), v('o iogurte', 'the yoghurt|the yogurt'),
  ], [
    s('Como um ovo de manhã.|Eu como um ovo de manhã.', 'I eat an egg in the morning.'),
    s('A sopa precisa de sal.', 'The soup needs salt.'),
    s('Bebo café sem açúcar.|Eu bebo café sem açúcar.', 'I drink coffee without sugar.'),
    s('Hoje comemos massa.', 'Today we eat pasta.|We eat pasta today.|Today we are eating pasta.'),
    s('O iogurte está no frigorífico.', 'The yoghurt is in the fridge.|The yogurt is in the fridge.'),
  ]),
  Lesson('u52l3', 'Legumes', [
    v('os legumes', 'the vegetables'), v('a batata', 'the potato'), v('a cenoura', 'the carrot'), v('a alface', 'the lettuce'), v('a cebola', 'the onion'),
  ], [
    s('Gosto de legumes.|Eu gosto de legumes.', 'I like vegetables.'),
    s('A sopa tem batata e cenoura.', 'The soup has potato and carrot.'),
    s('Compro alface no supermercado.|Eu compro alface no supermercado.', 'I buy lettuce at the supermarket.|I buy lettuce in the supermarket.'),
    s('Não gosto de cebola.|Eu não gosto de cebola.', 'I do not like onion.|I don\'t like onion.'),
    s('A cenoura é boa para os olhos.', 'Carrot is good for the eyes.|The carrot is good for the eyes.'),
  ]),
  Lesson('u52l4', 'Carne e peixe', [
    v('o frango', 'the chicken'), v('o bife', 'the steak'), v('a carne de vaca', 'the beef'), v('a carne de porco', 'the pork'), v('o atum', 'the tuna'),
  ], [
    s('Quero frango com arroz.|Eu quero frango com arroz.', 'I want chicken with rice.'),
    s('O bife está muito bom.', 'The steak is very good.'),
    s('Não como carne de porco.|Eu não como carne de porco.', 'I do not eat pork.|I don\'t eat pork.'),
    s('A carne de vaca é cara.', 'Beef is expensive.|The beef is expensive.'),
    s('Uma sandes de atum, por favor.', 'A tuna sandwich, please.'),
  ]),
]);

final unitWhereHowMuch = Unit('Onde, quem e quanto', 'Question words, places and amounts',
    '• In everyday speech questions often add "é que": "Onde é que moras?" means the same as "Onde moras?".\n\n'
    '• "Aqui" is near me, "aí" is near you, and "ali" is over there, away from both.\n\n'
    '• Place words take "de", which joins the article: "ao lado do banco", "em cima da mesa".\n\n'
    '• "Não" stays in the sentence with "nada" and "ninguém": "Não quero nada" (I don\'t want anything).',
    const Color(0xFF2F6FA8), const Color(0xFF20507B), [
  Lesson('u53l1', 'Perguntas', [
    v('quem', 'who'), v('o que', 'what'), v('onde', 'where'), v('quando', 'when'), v('porquê', 'why'), v('quanto', 'how much'),
  ], [
    s('Quem é ela?|Quem é que ela é?', 'Who is she?|Who\'s she?'),
    s('O que queres?|O que é que queres?|O que é que tu queres?', 'What do you want?'),
    s('Onde moras?|Onde é que moras?|Onde é que tu moras?', 'Where do you live?'),
    s('Quando chega o comboio?|Quando é que chega o comboio?|Quando é que o comboio chega?', 'When does the train arrive?'),
    s('Quanto custa?|Quanto é que custa?', 'How much does it cost?|How much is it?'),
  ]),
  Lesson('u53l2', 'Aqui e ali', [
    v('aqui', 'here'), v('aí', 'there (near you)|there'), v('ali', 'over there|there'), v('dentro de', 'inside'), v('fora de', 'outside'),
  ], [
    s('Estou aqui.|Eu estou aqui.', 'I am here.|I\'m here.'),
    s('A farmácia é ali.', 'The pharmacy is over there.|The pharmacy is there.'),
    s('O gato está dentro de casa.', 'The cat is inside the house.|The cat is indoors.'),
    s('Moro fora de Lisboa.|Eu moro fora de Lisboa.', 'I live outside Lisbon.'),
    s('Aqui está frio.|Está frio aqui.', 'It is cold here.|It\'s cold here.'),
  ]),
  Lesson('u53l3', 'Em cima, em baixo, ao lado', [
    v('em cima de', 'on top of|on'), v('debaixo de', 'under'), v('ao lado de', 'next to|beside'), v('atrás de', 'behind'), v('à frente de', 'in front of'), v('entre', 'between'),
  ], [
    s('A chave está em cima da mesa.', 'The key is on the table.|The key is on top of the table.'),
    s('O gato está debaixo da cadeira.', 'The cat is under the chair.'),
    s('O banco é ao lado da farmácia.', 'The bank is next to the pharmacy.|The bank is beside the pharmacy.'),
    s('O café fica atrás da estação.', 'The café is behind the station.|The cafe is behind the station.'),
    s('Moro entre o Porto e Braga.|Eu moro entre o Porto e Braga.', 'I live between Porto and Braga.'),
  ]),
  Lesson('u53l4', 'Tudo, nada, alguém', [
    v('pouco', 'little|not much'), v('tudo', 'everything|all'), v('nada', 'nothing|anything'), v('alguém', 'someone|somebody'), v('ninguém', 'nobody|no one'),
  ], [
    s('Falo pouco português.|Eu falo pouco português.', 'I speak little Portuguese.|I do not speak much Portuguese.|I don\'t speak much Portuguese.'),
    s('É tudo, obrigado.|É tudo, obrigada.', 'That is all, thank you.|That\'s all, thank you.|That is everything, thank you.|That\'s all, thanks.'),
    s('Não quero nada.|Eu não quero nada.', 'I do not want anything.|I don\'t want anything.|I want nothing.'),
    s('Está aí alguém?|Está alguém aí?', 'Is anyone there?|Is someone there?|Is anybody there?'),
    s('Não está ninguém em casa.', 'Nobody is home.|Nobody is at home.|There is nobody at home.|No one is home.|No one is at home.'),
  ]),
  Lesson('u53l5', 'Também, só, quase', [
    v('também', 'also|too'), v('só', 'only|just'), v('quase', 'almost'), v('demasiado', 'too much|too'), v('outra vez', 'again'),
  ], [
    s('Eu também quero.|Também quero.', 'I want it too.|I also want it.|I want some too.|I also want.|I want too.'),
    s('Só tenho cinco euros.|Eu só tenho cinco euros.', 'I only have five euros.|I have only five euros.|I just have five euros.'),
    s('São quase dez horas.', 'It is almost ten o\'clock.|It\'s almost ten o\'clock.|It is almost ten.|It\'s almost ten.'),
    s('É demasiado caro.', 'It is too expensive.|It\'s too expensive.'),
    s('Podes dizer outra vez?', 'Can you say it again?|Can you say that again?'),
  ]),
]);

final unitAroundMe = Unit('À minha volta', 'People, vehicles, the house and the neighbourhood',
    '• "Ir de" + vehicle: "Vou de carro", "Vou de bicicleta". On foot is "a pé".\n\n'
    '• "A pessoa" is always feminine, also for a man: "Ele é uma boa pessoa".\n\n'
    '• "A gente" means "we" in relaxed speech and takes the "ele/ela" form: "A gente vai" (we go).\n\n'
    '• "Ficar" says where a place is: "A padaria fica na praça".',
    const Color(0xFF4C8C4A), const Color(0xFF356634), [
  Lesson('u54l1', 'As pessoas que conheço', [
    v('a pessoa', 'the person'), v('a amiga', 'the friend (f)|the friend'), v('o namorado', 'the boyfriend'), v('a namorada', 'the girlfriend'), v('o vizinho', 'the neighbour|the neighbor'), v('o bebé', 'the baby'),
  ], [
    s('Ela é uma boa pessoa.', 'She is a good person.|She\'s a good person.'),
    s('A minha amiga mora aqui.', 'My friend lives here.'),
    s('O meu namorado é português.', 'My boyfriend is Portuguese.'),
    s('O vizinho é simpático.', 'The neighbour is nice.|The neighbor is nice.|The neighbour is friendly.|The neighbor is friendly.'),
    s('O bebé está a dormir.', 'The baby is sleeping.|The baby is asleep.'),
  ]),
  Lesson('u54l2', 'Veículos', [
    v('o carro', 'the car'), v('a bicicleta', 'the bicycle|the bike'), v('a mota', 'the motorbike|the motorcycle'), v('o avião', 'the plane|the airplane|the aeroplane'), v('o barco', 'the boat'),
  ], [
    s('Vou de carro para o trabalho.|Eu vou de carro para o trabalho.', 'I go to work by car.|I am going to work by car.|I drive to work.'),
    s('A bicicleta é azul.', 'The bicycle is blue.|The bike is blue.'),
    s('Ele tem uma mota.', 'He has a motorbike.|He has a motorcycle.'),
    s('O avião chega às dez.', 'The plane arrives at ten.|The airplane arrives at ten.'),
    s('Vamos de barco.|Nós vamos de barco.', 'We are going by boat.|We go by boat.|We\'re going by boat.|Let\'s go by boat.'),
  ]),
  Lesson('u54l3', 'Partes da casa', [
    v('a porta', 'the door'), v('a janela', 'the window'), v('a parede', 'the wall'), v('o chão', 'the floor'), v('a varanda', 'the balcony'), v('o jardim', 'the garden'),
  ], [
    s('A porta está aberta.', 'The door is open.'),
    s('Podes abrir a janela?', 'Can you open the window?'),
    s('A parede é verde.', 'The wall is green.'),
    s('O livro está no chão.', 'The book is on the floor.'),
    s('A casa tem uma varanda e um jardim.', 'The house has a balcony and a garden.'),
  ]),
  Lesson('u54l4', 'Móveis e aparelhos', [
    v('o sofá', 'the sofa|the couch'), v('o armário', 'the wardrobe|the cupboard|the closet'), v('o espelho', 'the mirror'), v('a televisão', 'the television|the TV'), v('a luz', 'the light'),
  ], [
    s('O gato está no sofá.', 'The cat is on the sofa.|The cat is on the couch.'),
    s('O casaco está no armário.', 'The coat is in the wardrobe.|The coat is in the closet.|The jacket is in the wardrobe.|The coat is in the cupboard.'),
    s('A televisão está na sala.', 'The television is in the living room.|The TV is in the living room.'),
    s('Não há luz.', 'There is no light.|There\'s no light.|There is no electricity.|There is no power.'),
    s('O espelho está na parede.', 'The mirror is on the wall.'),
  ]),
  Lesson('u54l5', 'No bairro', [
    v('o restaurante', 'the restaurant'), v('a padaria', 'the bakery'), v('a igreja', 'the church'), v('o parque', 'the park'), v('a biblioteca', 'the library'),
  ], [
    s('O restaurante fecha às onze.', 'The restaurant closes at eleven.'),
    s('Compro pão na padaria.|Eu compro pão na padaria.', 'I buy bread at the bakery.|I buy bread in the bakery.'),
    s('A igreja é na praça.', 'The church is in the square.'),
    s('As crianças estão no parque.', 'The children are in the park.|The kids are in the park.|The children are at the park.'),
    s('A biblioteca fica perto da escola.', 'The library is near the school.|The library is close to the school.'),
  ]),
]);

final unitDescribe = Unit('Descrever as coisas', 'Big, small, good, bad, colours and opposites',
    '• Most adjectives change with the noun: "o copo limpo", "a mesa limpa". Those ending in "-e", such as "grande" and "forte", keep one form for both.\n\n'
    '• "Bom" becomes "boa" and "mau" becomes "má": "um bom livro", "uma boa ideia".\n\n'
    '• Use "ser" for what something is like ("A casa é grande") and "estar" for its state now ("O copo está cheio").\n\n'
    '• "Cor-de-rosa" and "cor de laranja" never change.',
    const Color(0xFF8A5BB0), const Color(0xFF654183), [
  Lesson('u55l1', 'Mais cores', [
    v('branco', 'white'), v('castanho', 'brown'), v('cinzento', 'grey|gray'), v('cor de laranja', 'orange (colour)|orange'), v('cor-de-rosa', 'pink'), v('roxo', 'purple'),
  ], [
    s('O carro é branco.', 'The car is white.'),
    s('Tenho um cão castanho.|Eu tenho um cão castanho.', 'I have a brown dog.'),
    s('O céu está cinzento.', 'The sky is grey.|The sky is gray.'),
    s('A camisa é cor-de-rosa.', 'The shirt is pink.'),
    s('O vestido é roxo.', 'The dress is purple.'),
  ]),
  Lesson('u55l2', 'Grande ou pequeno', [
    v('grande', 'big|large'), v('pequeno', 'small|little'), v('bom', 'good'), v('mau', 'bad'), v('bonito', 'beautiful|pretty|nice'), v('feio', 'ugly'),
  ], [
    s('A casa é grande.', 'The house is big.|The house is large.'),
    s('O quarto é pequeno.', 'The room is small.|The bedroom is small.'),
    s('O vinho é bom.', 'The wine is good.'),
    s('Hoje o tempo está mau.|O tempo está mau hoje.', 'The weather is bad today.|Today the weather is bad.'),
    s('O Porto é muito bonito.', 'Porto is very beautiful.|Porto is very pretty.'),
  ]),
  Lesson('u55l3', 'Cheio ou vazio', [
    v('cheio', 'full'), v('vazio', 'empty'), v('limpo', 'clean'), v('sujo', 'dirty'), v('fechado', 'closed'),
  ], [
    s('O autocarro está cheio.', 'The bus is full.'),
    s('O copo está vazio.', 'The glass is empty.'),
    s('O prato está limpo.', 'The plate is clean.'),
    s('O chão está sujo.', 'The floor is dirty.'),
    s('O museu está fechado hoje.|Hoje o museu está fechado.', 'The museum is closed today.|Today the museum is closed.'),
  ]),
  Lesson('u55l4', 'Fácil ou difícil', [
    v('fácil', 'easy'), v('difícil', 'difficult|hard'), v('forte', 'strong'), v('fraco', 'weak'), v('rico', 'rich'), v('pobre', 'poor'),
  ], [
    s('O exame é fácil.', 'The exam is easy.'),
    s('O português não é difícil.', 'Portuguese is not difficult.|Portuguese is not hard.|Portuguese isn\'t difficult.|Portuguese isn\'t hard.'),
    s('O café é muito forte.', 'The coffee is very strong.'),
    s('A internet está fraca.', 'The internet is weak.'),
    s('Ele é rico, mas não é feliz.', 'He is rich, but he is not happy.|He\'s rich, but he\'s not happy.|He is rich but not happy.'),
  ]),
  Lesson('u55l5', 'Coisas que levo comigo', [
    v('o relógio', 'the watch|the clock'), v('os óculos', 'the glasses'), v('a mochila', 'the backpack|the rucksack'), v('o saco', 'the bag'), v('o guarda-chuva', 'the umbrella'),
  ], [
    s('O meu relógio é novo.', 'My watch is new.|My clock is new.'),
    s('Onde estão os meus óculos?|Onde é que estão os meus óculos?', 'Where are my glasses?'),
    s('O livro está na mochila.', 'The book is in the backpack.|The book is in the rucksack.'),
    s('Quer um saco?', 'Do you want a bag?|Would you like a bag?'),
    s('Está a chover, leva o guarda-chuva.', 'It is raining, take the umbrella.|It\'s raining, take the umbrella.|It is raining, take your umbrella.'),
  ]),
]);

/// Glosses of words that first appear here.
const Map<String, String> hintsI = {
  'garrafa': 'bottle',
  'chávena': 'cup',
  'faca': 'knife',
  'garfo': 'fork',
  'colher': 'spoon',
  'ovo': 'egg',
  'massa': 'pasta',
  'iogurte': 'yoghurt',
  'legumes': 'vegetables',
  'batata': 'potato',
  'cenoura': 'carrot',
  'alface': 'lettuce',
  'frango': 'chicken',
  'bife': 'steak',
  'atum': 'tuna',
  'porquê': 'why',
  'aí': 'there (near you)',
  'dentro': 'inside',
  'entre': 'between',
  'namorado': 'boyfriend',
  'vizinho': 'neighbour',
  'bebé': 'baby',
  'bicicleta': 'bicycle',
  'mota': 'motorbike',
  'avião': 'plane',
  'barco': 'boat',
  'parede': 'wall',
  'chão': 'floor',
  'armário': 'wardrobe / cupboard',
  'espelho': 'mirror',
  'padaria': 'bakery',
  'parque': 'park',
  'biblioteca': 'library',
  'crianças': 'children',
  'castanho': 'brown',
  'cinzento': 'grey',
  'cor': 'colour',
  'cor-de-rosa': 'pink',
  'roxo': 'purple',
  'céu': 'sky',
  'mau': 'bad',
  'feio': 'ugly',
  'vazio': 'empty',
  'limpo': 'clean',
  'sujo': 'dirty',
  'pobre': 'poor',
  'fraca': 'weak (f)',
  'relógio': 'watch / clock',
  'óculos': 'glasses',
  'saco': 'bag',
};
