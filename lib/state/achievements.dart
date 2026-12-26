import '../widgets/icons.dart';

class Achievement {
  final String id, name, metric;
  final Ic icon;
  final List<int> tiers;
  final String Function(int n) desc;
  const Achievement(this.id, this.name, this.icon, this.metric, this.tiers, this.desc);
}

const tierNames = ['Bronze', 'Silver', 'Gold', 'Platinum', 'Legend'];

final achievements = [
  Achievement('labareda', 'Labareda', Ic.flame, 'bestStreak', [3, 7, 30, 100, 365], (n) => 'Reach a $n-day streak'),
  Achievement('sabio', 'Sábio', Ic.brain, 'xp', [100, 500, 2000, 10000], (n) => 'Earn $n XP'),
  Achievement('estudioso', 'Estudioso', Ic.books, 'words', [10, 40, 100, 200], (n) => 'Learn $n words'),
  Achievement('elefante', 'Memória de Elefante', Ic.elephant, 'strong', [5, 25, 100, 300], (n) => 'Make $n words strong'),
  Achievement('jardineiro', 'Jardineiro', Ic.review, 'reviews', [1, 10, 50, 150], (n) => 'Finish $n daily review${n == 1 ? '' : 's'}'),
  Achievement('perfeccionista', 'Perfeccionista', Ic.target, 'perfect', [1, 5, 15, 40], (n) => 'Finish $n perfect lesson${n == 1 ? '' : 's'}'),
  Achievement('fadista', 'Fadista', Ic.guitar, 'night', [1, 5, 15], (n) => 'Finish $n lesson${n == 1 ? '' : 's'} after 9 PM'),
  Achievement('madrugador', 'Galo da Madrugada', Ic.sunrise, 'early', [1, 5, 15], (n) => 'Finish $n lesson${n == 1 ? '' : 's'} before 8 AM'),
  Achievement('navegador', 'Navegador', Ic.boat, 'lessons', [1, 5, 15, 30], (n) => 'Complete $n lesson${n == 1 ? '' : 's'}'),
  Achievement('pastel', 'Pastel de Nata', Ic.nata, 'gemsTotal', [100, 500, 2000], (n) => 'Earn $n gems'),
  Achievement('aventureiro', 'Aventureiro', Ic.map, 'quests', [1, 10, 50, 150], (n) => 'Complete $n daily quests'),
  Achievement('imparavel', 'Imparável', Ic.bolt, 'bestCombo', [5, 10, 20], (n) => 'Get $n correct in a row'),
  Achievement('azulejista', 'Azulejista', Ic.tile, 'practice', [1, 10, 30], (n) => 'Finish $n practice session${n == 1 ? '' : 's'}'),
  Achievement('contador', 'Contador de Histórias', Ic.story, 'stories', [1, 5, 15], (n) => 'Complete $n stories'),
  Achievement('gelado', 'Gelado', Ic.freeze, 'freezesUsed', [1, 3, 10], (n) => 'Save your streak with $n freezes'),
  Achievement('metodico', 'Metódico', Ic.medal, 'goals', [1, 7, 30], (n) => 'Reach your daily goal $n times'),
  Achievement('feirante', 'Feirante', Ic.bag, 'purchases', [1, 5, 10], (n) => 'Buy $n item${n == 1 ? '' : 's'} in the shop'),
];

int tierFor(Achievement a, int v) => a.tiers.where((t) => v >= t).length;
