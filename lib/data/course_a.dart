import 'package:flutter/material.dart';
import '../models.dart';
import 'builders.dart';

final List<Unit> unitsA = [
  Unit('Compras e dinheiro', 'Shop at the market and in the stores',
      '• Prices: "Quanto custa?" (one thing) and "Quanto custam?" (several). "Quanto é?" works for a total.\n\n'
      '• Money: the currency is "o euro", the cents are "os cêntimos". Say "dois euros e cinquenta" (2.50).\n\n'
      '• Polite shop phrases: "Queria..." (I would like...), "Tem...?" (Do you have...?), "Posso provar?" (May I try it on?).\n\n'
      '• Window shopping is "ver as montras". A "montra" is a shop window, never a "vitrine".\n\n'
      '• Colours agree with the noun: "o casaco preto", "a camisa preta", "os sapatos pretos". "Azul" and "verde" do not change for gender.',
      const Color(0xFFE5A800), const Color(0xFFB38400), [
    Lesson('u9l1', 'No mercado', [
      v('a fruta', 'the fruit|fruit', '🍓'), v('a laranja', 'the orange|orange', '🍊'), v('a maçã', 'the apple|apple', '🍏'),
      v('a banana', 'the banana|banana', '🍌'), v('o tomate', 'the tomato|tomato', '🍅'),
    ], [
      s('Queria um quilo de laranjas.|Queria um quilo de laranjas, por favor.', 'I would like a kilo of oranges.|I would like one kilo of oranges.|I\'d like a kilo of oranges.|I\'d like one kilo of oranges.'),
      s('Quanto custa a fruta?|Quanto é a fruta?', 'How much does the fruit cost?|How much is the fruit?'),
      s('As maçãs estão frescas.', 'The apples are fresh.'),
      s('Eu compro bananas e tomates.|Compro bananas e tomates.', 'I buy bananas and tomatoes.|I am buying bananas and tomatoes.|I\'m buying bananas and tomatoes.'),
    ]),
    Lesson('u9l2', 'Dinheiro', [
      v('o dinheiro', 'the money|money', '💶'), v('o euro', 'the euro|euro', '💶'), v('o cêntimo', 'the cent|cent'),
      v('a carteira', 'the wallet|wallet', '👛'), v('o troco', 'the change|change', '🪙'),
    ], [
      s('Quanto custa isto?|Quanto é isto?', 'How much does this cost?|How much is this?'),
      s('Custa dois euros e cinquenta cêntimos.|Custa dois euros e cinquenta.', 'It costs two euros and fifty cents.|It costs two euros fifty.'),
      s('Não tenho troco.', "I do not have change.|I don't have change.|I have no change."),
      s('A carteira está na mala.', 'The wallet is in the bag.'),
    ]),
    Lesson('u9l3', 'Roupa', [
      v('o casaco', 'the jacket|jacket|the coat|coat', '🧥'), v('as calças', 'the trousers|trousers|the pants|pants', '👖'),
      v('os sapatos', 'the shoes|shoes', '👞'), v('o vestido', 'the dress|dress', '👗'), v('a camisa', 'the shirt|shirt', '👔'),
    ], [
      s('Gosto deste casaco.|Eu gosto deste casaco.', 'I like this jacket.|I like this coat.'),
      s('Os sapatos são caros.', 'The shoes are expensive.'),
      s('Posso provar o vestido?', 'May I try on the dress?|Can I try on the dress?'),
      s('As calças são pequenas.', 'The trousers are small.|The pants are small.'),
    ]),
    Lesson('u9l4', 'Na loja', [
      v('a loja', 'the shop|shop|the store|store', '🏪'), v('a montra', 'the shop window|shop window|window', '🪟'),
      v('o tamanho', 'the size|size', '📏'), v('caro', 'expensive', '💸'), v('barato', 'cheap', '🏷️'),
    ], [
      s('A montra é muito bonita.', 'The shop window is very beautiful.|The shop window is very pretty.'),
      s('Este tamanho é pequeno.|Este tamanho é demasiado pequeno.', 'This size is small.|This size is too small.'),
      s('Está muito caro.|É muito caro.', 'It is very expensive.|It\'s very expensive.'),
      s('Tem um tamanho maior?', 'Do you have a bigger size?|Do you have a larger size?'),
    ]),
    Lesson('u9l5', 'Cores', [
      v('vermelho', 'red', '🔴'), v('azul', 'blue', '🔵'), v('verde', 'green', '🟢'), v('amarelo', 'yellow', '🟡'), v('preto', 'black', '⚫'),
    ], [
      s('O casaco é preto.', 'The jacket is black.|The coat is black.'),
      s('Prefiro a camisa branca.|Eu prefiro a camisa branca.', 'I prefer the white shirt.'),
      s('A casa é amarela e azul.', 'The house is yellow and blue.'),
      s('O elétrico de Lisboa é amarelo e branco.', 'The Lisbon tram is yellow and white.'),
    ]),
  ]),
  Unit('No restaurante', 'Book a table, order and ask for the bill',
      '• Order with "Queria..." or "Para mim, ..." (For me, ...). To ask politely: "Pode trazer-me a ementa?" (the menu is "a ementa", not "o cardápio").\n\n'
      '• Pronouns after the verb with a hyphen: "traz-me", "dá-me", "pode trazer-me".\n\n'
      '• Waiters are "o empregado / a empregada". Call them with "Se faz favor!" or "Desculpe!".\n\n'
      '• Before the meal you may get "o couvert": bread, olives, butter. You pay only what you eat.\n\n'
      '• Say "Bom apetite!" before eating and "A conta, se faz favor" at the end.',
      const Color(0xFF4F5BD5), const Color(0xFF3A44A8), [
    Lesson('u10l1', 'A mesa', [
      v('a ementa', 'the menu|menu', '📜'), v('o empregado', 'the waiter|waiter', '🧑‍🍳'), v('a empregada', 'the waitress|waitress'),
      v('a reserva', 'the reservation|reservation|the booking|booking', '📞'), v('o prato', 'the dish|dish|the plate|plate', '🍽️'),
    ], [
      s('Queria reservar uma mesa para dois.', 'I would like to book a table for two.|I would like to reserve a table for two.|I\'d like to book a table for two.|I\'d like to reserve a table for two.'),
      s('Pode trazer a ementa, por favor?|Pode trazer-me a ementa, por favor?', 'Could you bring the menu, please?|Can you bring me the menu, please?|Can you bring the menu, please?'),
      s('O empregado é muito simpático.', 'The waiter is very nice.'),
      s('Tenho uma reserva para as oito.|Tenho uma reserva às oito.|Eu tenho uma reserva para as oito.|Eu tenho uma reserva às oito.', 'I have a reservation for eight.|I have a booking for eight.|I have a reservation at eight.'),
    ]),
    Lesson('u10l2', 'Pedir comida', [
      v('o prato do dia', 'the dish of the day|dish of the day|the daily special|daily special', '⭐'), v('a entrada', 'the starter|starter', '🥖'),
      v('o bacalhau', 'the cod|cod|salted cod', '🐟'), v('as batatas', 'the potatoes|potatoes', '🥔'), v('a salada', 'the salad|salad', '🥗'),
    ], [
      s('Hoje o prato do dia é bacalhau.', 'Today the dish of the day is cod.|Today the special is cod.'),
      s('Para mim, a salada.', 'For me, the salad.'),
      s('Queria o bacalhau com batatas.', 'I would like the cod with potatoes.|I\'d like the cod with potatoes.'),
      s('De entrada, queria a sopa.|Como entrada, queria a sopa.', 'As a starter, I would like the soup.|For starters, I would like the soup.|As a starter, I\'d like the soup.|For starters, I\'d like the soup.'),
    ]),
    Lesson('u10l3', 'Bebidas e sobremesas', [
      v('o vinho tinto', 'the red wine|red wine', '🍷'), v('o vinho branco', 'the white wine|white wine', '🥂'),
      v('a água com gás', 'the sparkling water|sparkling water', '🫧'), v('o gelado', 'the ice cream|ice cream', '🍦'), v('o bolo', 'the cake|cake', '🍰'),
    ], [
      s('Um copo de vinho tinto, por favor.', 'A glass of red wine, please.'),
      s('Queria uma água com gás.', 'I would like a sparkling water.|I\'d like a sparkling water.'),
      s('De sobremesa, um gelado de chocolate.|Para sobremesa, um gelado de chocolate.', 'For dessert, a chocolate ice cream.|For dessert, a chocolate ice-cream.'),
      s('O bolo de chocolate é delicioso.', 'The chocolate cake is delicious.'),
    ]),
    Lesson('u10l4', 'A conta', [
      v('a conta', 'the bill|bill|the check|check', '🧾'), v('a gorjeta', 'the tip|tip', '🪙'), v('pagar', 'to pay', '💳'),
      v('o cartão', 'the card|card', '💳'), v('a fatura', 'the invoice|invoice|the receipt|receipt'),
    ], [
      s('A conta, se faz favor.|A conta, por favor.', 'The bill, please.|The check, please.'),
      s('Posso pagar com cartão?', 'Can I pay by card?|Can I pay with a card?|May I pay by card?'),
      s('Vamos pagar em dinheiro.|Vamos pagar a dinheiro.', 'We are going to pay in cash.|We will pay in cash.|We will pay cash.|We\'re going to pay in cash.|We\'ll pay in cash.|We\'ll pay cash.'),
      s('Está tudo delicioso, obrigada.|Está tudo delicioso, obrigado.', 'Everything is delicious, thank you.'),
    ]),
    Lesson('u10l5', 'Gostos e dietas', [
      v('vegetariano', 'vegetarian', '🥬'), v('a alergia', 'the allergy|allergy', '🤧'), v('picante', 'spicy', '🌶️'),
      v('doce', 'sweet', '🍬'), v('salgado', 'salty'),
    ], [
      s('Sou vegetariano.|Sou vegetariana.|Eu sou vegetariana.', 'I am vegetarian.|I\'m vegetarian.'),
      s('Tenho alergia a marisco.|Eu tenho alergia a marisco.', 'I am allergic to seafood.|I have an allergy to seafood.|I\'m allergic to seafood.'),
      s('A sopa está muito salgada.', 'The soup is very salty.'),
      s('Gosto de comida picante.|Eu gosto de comida picante.', 'I like spicy food.'),
    ]),
  ]),
  Unit('Saúde e corpo', 'Describe pain, visit the doctor and the pharmacy',
      '• To say something hurts, pt-PT uses "doer" like "gostar": "Dói-me a cabeça" (my head hurts), "Doem-me os pés" (my feet hurt).\n\n'
      '• Or use "ter dor de...": "Tenho dor de cabeça", "dor de dentes", "dor de garganta".\n\n'
      '• A cold is "uma constipação": "Estou constipado" (never "resfriado"). Fever is "febre".\n\n'
      '• The emergency number across Europe is 112. "As urgências" is the hospital emergency room.\n\n'
      '• Body parts take the article, not "my": "Lavo as mãos" (I wash my hands).',
      const Color(0xFF7BAE1E), const Color(0xFF5A8514), [
    Lesson('u11l1', 'O corpo', [
      v('a cabeça', 'the head|head', '🙂'), v('a mão', 'the hand|hand', '✋'), v('o pé', 'the foot|foot', '🦶'),
      v('o braço', 'the arm|arm', '💪'), v('a perna', 'the leg|leg', '🦵'),
    ], [
      s('Dói-me a cabeça.', 'My head hurts.|I have a headache.'),
      s('Doem-me os pés.', 'My feet hurt.'),
      s('A minha perna está bem.', 'My leg is fine.|My leg is OK.'),
      s('Lavo as mãos antes de comer.|Eu lavo as mãos antes de comer.', 'I wash my hands before eating.|I wash my hands before I eat.'),
    ]),
    Lesson('u11l2', 'A cara', [
      v('o olho', 'the eye|eye', '👁️'), v('o nariz', 'the nose|nose', '👃'), v('a boca', 'the mouth|mouth', '👄'),
      v('o dente', 'the tooth|tooth', '🦷'), v('o cabelo', 'the hair|hair', '💇'),
    ], [
      s('Ela tem olhos verdes.', 'She has green eyes.'),
      s('Escovo os dentes duas vezes por dia.|Lavo os dentes duas vezes por dia.|Eu escovo os dentes duas vezes por dia.|Eu lavo os dentes duas vezes por dia.', 'I brush my teeth twice a day.|I brush my teeth two times a day.'),
      s('O meu irmão tem cabelo preto.|O meu irmão tem o cabelo preto.', 'My brother has black hair.'),
      s('Tenho dor de dentes.|Eu tenho dor de dentes.', 'I have a toothache.'),
    ]),
    Lesson('u11l3', 'Estou doente', [
      v('a febre', 'the fever|fever', '🤒'), v('a tosse', 'the cough|cough'), v('a constipação', 'the cold|cold', '🤧'),
      v('o médico', 'the doctor|doctor', '👨‍⚕️'), v('o hospital', 'the hospital|hospital', '🏥'),
    ], [
      s('Estou constipado.|Estou constipada.|Eu estou constipado.|Eu estou constipada.', 'I have a cold.|I am down with a cold.|I\'m down with a cold.'),
      s('Tenho febre e tosse.|Eu tenho febre e tosse.', 'I have a fever and a cough.|I have fever and cough.'),
      s('Preciso de um médico.|Eu preciso de um médico.', 'I need a doctor.'),
      s('Vou ao hospital.|Eu vou ao hospital.', 'I am going to the hospital.|I go to the hospital.|I\'m going to the hospital.'),
    ]),
    Lesson('u11l4', 'Na farmácia', [
      v('o medicamento', 'the medicine|medicine', '💊'), v('o comprimido', 'the tablet|tablet|the pill|pill'), v('a receita', 'the prescription|prescription', '📄'),
      v('o xarope', 'the syrup|syrup|the cough syrup', '🍯'), v('o termómetro', 'the thermometer|thermometer', '🌡️'),
    ], [
      s('Tome um comprimido de manhã.', 'Take one tablet in the morning.|Take a pill in the morning.'),
      s('Tenho uma receita do médico.|Eu tenho uma receita do médico.', 'I have a prescription from the doctor.'),
      s('O xarope é para a tosse.', 'The syrup is for the cough.'),
      s('Precisa de receita para este medicamento?', 'Do you need a prescription for this medicine?|Is a prescription needed for this medicine?'),
    ]),
    Lesson('u11l5', 'Consulta', [
      v('a consulta', 'the appointment|appointment|the consultation', '📅'), v('as urgências', 'the emergency room|emergency room|the emergency department|emergencies', '🚑'),
      v('a dor', 'the pain|pain|ache', '😖'), v('a saúde', 'health|the health', '❤️‍🩹'), v('descansar', 'to rest', '🛌'),
    ], [
      s('Tenho uma consulta amanhã.|Eu tenho uma consulta amanhã.', 'I have an appointment tomorrow.'),
      s('Preciso de descansar.|Eu preciso de descansar.', 'I need to rest.'),
      s('Onde ficam as urgências?', 'Where is the emergency room?|Where are the emergency rooms?|Where\'s the emergency room?'),
      s('Estás melhor?|Já estás melhor?|Tu estás melhor?', 'Are you better?|Do you feel better?'),
    ]),
  ]),
  Unit('Trabalho e estudos', 'Talk about jobs, school and university',
      '• Jobs after "ser" take no article: "Sou professor", "Ela é enfermeira" (not "um professor").\n\n'
      '• Contractions are everywhere: em + a = na ("na escola"), de + o = do ("do chefe"), a + o = ao ("vou ao escritório"), por + o = pelo.\n\n'
      '• Feminine jobs: o professor → a professora; o enfermeiro → a enfermeira; o médico → a médica.\n\n'
      '• At university you pay "a propina" (tuition fee) and take "um exame". The university is "a faculdade" or "a universidade".\n\n'
      '• Times: "das nove às cinco" (from nine to five).',
      const Color(0xFF9A6B3F), const Color(0xFF73502E), [
    Lesson('u12l1', 'Profissões', [
      v('o professor', 'the teacher|teacher', '👩‍🏫'), v('o engenheiro', 'the engineer|engineer', '👷'), v('o enfermeiro', 'the nurse|nurse', '🧑‍⚕️'),
      v('o cozinheiro', 'the cook|cook|the chef|chef', '👨‍🍳'), v('o advogado', 'the lawyer|lawyer', '⚖️'),
    ], [
      s('O meu pai é engenheiro.', 'My father is an engineer.|My dad is an engineer.'),
      s('Ela é enfermeira no hospital.', 'She is a nurse at the hospital.|She is a nurse in the hospital.|She\'s a nurse at the hospital.|She\'s a nurse in the hospital.'),
      s('Qual é a tua profissão?', 'What is your profession?|What do you do for a living?|What\'s your profession?'),
      s('Sou professor de inglês.|Eu sou professor de inglês.|Sou professora de inglês.', 'I am an English teacher.|I am a teacher of English.|I\'m an English teacher.|I\'m a teacher of English.'),
    ]),
    Lesson('u12l2', 'No escritório', [
      v('o escritório', 'the office|office', '🏢'), v('a reunião', 'the meeting|meeting', '🗓️'), v('o chefe', 'the boss|boss', '🕴️'),
      v('o colega', 'the colleague|colleague|the coworker|coworker', '🧑‍💼'), v('o horário', 'the schedule|schedule|the timetable|timetable', '⏰'),
    ], [
      s('Tenho uma reunião às dez.|Eu tenho uma reunião às dez.', 'I have a meeting at ten.'),
      s('O meu chefe é muito simpático.', 'My boss is very nice.'),
      s('Os meus colegas almoçam comigo.', 'My colleagues have lunch with me.|My colleagues eat lunch with me.'),
      s('O horário é das nove às cinco.', 'The schedule is from nine to five.|The hours are from nine to five.'),
    ]),
    Lesson('u12l3', 'A escola', [
      v('a escola', 'the school|school', '🏫'), v('a aula', 'the class|class|the lesson|lesson', '📖'), v('o aluno', 'the student|student|the pupil|pupil', '🧒'),
      v('o livro', 'the book|book', '📕'), v('o caderno', 'the notebook|notebook', '📓'),
    ], [
      s('A aula começa às nove.', 'The class starts at nine.|The class begins at nine.|The lesson starts at nine.'),
      s('Os alunos estão na sala.', 'The students are in the classroom.|The pupils are in the classroom.'),
      s('O livro está na mochila.', 'The book is in the backpack.|The book is in the schoolbag.'),
      s('Hoje não há aulas.', 'There are no classes today.|There is no school today.|There\'s no school today.'),
    ]),
    Lesson('u12l4', 'A universidade', [
      v('a universidade', 'the university|university', '🎓'), v('a faculdade', 'the faculty|faculty|the college|college|the university'), v('a propina', 'the tuition fee|tuition fee|tuition|the tuition', '💰'),
      v('o exame', 'the exam|exam', '📝'), v('a nota', 'the grade|grade|the mark|mark'),
    ], [
      s('Estudo na Universidade de Coimbra.|Eu estudo na Universidade de Coimbra.', 'I study at the University of Coimbra.'),
      s('A propina é cara.', 'The tuition fee is expensive.|The tuition is expensive.'),
      s('Tenho um exame na sexta-feira.|Eu tenho um exame na sexta-feira.', 'I have an exam on Friday.'),
      s('Quero tirar boas notas.|Eu quero tirar boas notas.', 'I want to get good grades.|I want to get good marks.'),
    ]),
    Lesson('u12l5', 'Procurar emprego', [
      v('o emprego', 'the job|job', '💼'), v('o salário', 'the salary|salary', '💶'), v('a entrevista', 'the interview|interview', '🗣️'),
      v('o currículo', 'the CV|CV|the resume|resume', '📄'), v('procurar', 'to look for|to search for', '🔍'),
    ], [
      s('Estou a procurar emprego.|Eu estou a procurar emprego.', 'I am looking for a job.|I am looking for work.|I\'m looking for a job.|I\'m looking for work.'),
      s('Tenho uma entrevista amanhã.|Eu tenho uma entrevista amanhã.', 'I have an interview tomorrow.'),
      s('O salário é bom.', 'The salary is good.'),
      s('Vou enviar o currículo hoje.|Envio o currículo hoje.|Eu vou enviar o currículo hoje.|Eu envio o currículo hoje.', 'I am going to send the CV today.|I will send the CV today.|I am sending the CV today.|I\'m going to send the CV today.|I\'ll send the CV today.|I\'m sending the CV today.'),
    ]),
  ]),
  Unit('Direções e comboios', 'Ask the way and travel by train',
      '• Polite directions use the "o senhor / a senhora" imperative: "Siga em frente", "Vire à esquerda", "Atravesse a rua".\n\n'
      '• Ask with "Pode dizer-me onde fica...?" or "Desculpe, onde é...?". The pronoun goes after the verb: "dizer-me", "ajudar-me".\n\n'
      '• Trains: "o comboio" (CP is the national company). A return ticket is "ida e volta"; one-way is "só de ida".\n\n'
      '• The platform is "o cais" (or "a linha"). Validate your ticket before boarding on suburban lines.\n\n'
      '• "Atrasado" means late: "O comboio está atrasado".',
      const Color(0xFFB13FBF), const Color(0xFF862E92), [
    Lesson('u13l1', 'Pedir direções', [
      v('virar', 'to turn', '↪️'), v('seguir', 'to follow|to go on|to continue'), v('atravessar', 'to cross', '🚶'),
      v('o semáforo', 'the traffic light|traffic light|the traffic lights', '🚦'), v('a esquina', 'the corner|corner'),
    ], [
      s('Vire à esquerda no semáforo.', 'Turn left at the traffic light.|Turn left at the traffic lights.'),
      s('Siga sempre em frente.', 'Keep going straight ahead.|Go straight ahead.|Always go straight ahead.'),
      s('Atravesse a rua e vire à direita.', 'Cross the street and turn right.'),
      s('Pode dizer-me onde fica a estação?', 'Can you tell me where the station is?|Could you tell me where the station is?'),
    ]),
    Lesson('u13l2', 'Bilhetes', [
      v('a bilheteira', 'the ticket office|ticket office|the box office', '🎟️'), v('ida e volta', 'return|round trip|return ticket'),
      v('validar', 'to validate', '✅'), v('o passageiro', 'the passenger|passenger', '🧳'), v('o desconto', 'the discount|discount', '🏷️'),
    ], [
      s('Dois bilhetes de ida e volta para o Porto, por favor.', 'Two return tickets to Porto, please.|Two round-trip tickets to Porto, please.'),
      s('Tenho de validar o bilhete.|Eu tenho de validar o bilhete.', 'I have to validate the ticket.|I need to validate the ticket.'),
      s('A bilheteira fecha às oito.', 'The ticket office closes at eight.'),
      s('Há desconto para estudantes?', 'Is there a discount for students?|Is there a student discount?'),
    ]),
    Lesson('u13l3', 'No comboio', [
      v('o cais', 'the platform|platform', '🛤️'), v('a carruagem', 'the carriage|carriage|the train car', '🚃'), v('o lugar', 'the seat|seat|the place', '💺'),
      v('o atraso', 'the delay|delay', '⏳'), v('a chegada', 'the arrival|arrival', '🛬'),
    ], [
      s('O comboio parte do cais três.|O comboio sai do cais três.', 'The train leaves from platform three.|The train departs from platform three.'),
      s('O meu lugar é na carruagem cinco.', 'My seat is in carriage five.|My seat is in car five.'),
      s('O comboio está atrasado.', 'The train is late.|The train is delayed.'),
      s('A que horas chega a Lisboa?|A que horas chega o comboio a Lisboa?', 'What time does it arrive in Lisbon?|What time does it get to Lisbon?|What time does the train arrive in Lisbon?'),
    ]),
    Lesson('u13l4', 'Viajar', [
      v('a bagagem', 'the luggage|luggage|the baggage|baggage', '🧳'), v('o mapa', 'the map|map', '🗺️'), v('o turista', 'the tourist|tourist', '📸'),
      v('o guia', 'the guide|guide', '🧭'), v('perdido', 'lost', '❓'),
    ], [
      s('Estou perdido. Pode ajudar-me?|Estou perdida. Pode ajudar-me?|Eu estou perdido. Pode ajudar-me?|Eu estou perdida. Pode ajudar-me?', 'I am lost. Can you help me?|I am lost. Could you help me?|I\'m lost. Can you help me?|I\'m lost. Could you help me?'),
      s('Preciso de um mapa da cidade.|Eu preciso de um mapa da cidade.', 'I need a map of the city.'),
      s('O guia fala inglês.', 'The guide speaks English.'),
      s('Os turistas tiram fotografias.', 'The tourists take photos.|The tourists take pictures.|The tourists take photographs.'),
    ]),
  ]),
];
