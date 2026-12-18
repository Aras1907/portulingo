class Achievement {
  final String id, name, emoji, metric;
  final List<int> tiers;
  final String Function(int n) desc;
  const Achievement(this.id, this.name, this.emoji, this.metric, this.tiers, this.desc);
}

const tierNames = ['Bronze', 'Silver', 'Gold', 'Platinum', 'Legend'];

final achievements = [
  Achievement('labareda', 'Labareda', '🔥', 'bestStreak', [3, 7, 30, 100, 365], (n) => 'Reach a $n-day streak'),
  Achievement('sabio', 'Sábio', '🧠', 'xp', [100, 500, 2000, 10000], (n) => 'Earn $n XP'),
  Achievement('estudioso', 'Estudioso', '📚', 'words', [10, 40, 100, 200], (n) => 'Learn $n words'),
  Achievement('perfeccionista', 'Perfeccionista', '🎯', 'perfect', [1, 5, 15, 40], (n) => 'Finish $n perfect lessons'),
  Achievement('fadista', 'Fadista', '🎸', 'night', [1, 5, 15], (n) => 'Finish $n lessons after 9 PM'),
  Achievement('madrugador', 'Galo da Madrugada', '🌅', 'early', [1, 5, 15], (n) => 'Finish $n lessons before 8 AM'),
  Achievement('navegador', 'Navegador', '⛵', 'lessons', [1, 5, 15, 30], (n) => 'Complete $n lessons'),
  Achievement('pastel', 'Pastel de Nata', '🥧', 'gemsTotal', [100, 500, 2000], (n) => 'Earn $n gems'),
  Achievement('aventureiro', 'Aventureiro', '🗺️', 'quests', [1, 10, 50, 150], (n) => 'Complete $n daily quests'),
  Achievement('imparavel', 'Imparável', '⚡', 'bestCombo', [5, 10, 20], (n) => 'Get $n correct in a row'),
  Achievement('azulejista', 'Azulejista', '🧩', 'practice', [1, 10, 30], (n) => 'Finish $n practice sessions'),
  Achievement('contador', 'Contador de Histórias', '📖', 'stories', [1, 5, 15], (n) => 'Complete $n stories'),
  Achievement('trepador', 'Trepador', '🏆', 'promotions', [1, 3, 6], (n) => 'Get promoted $n times in leagues'),
  Achievement('gelado', 'Gelado', '🧊', 'freezesUsed', [1, 3, 10], (n) => 'Save your streak with $n freezes'),
  Achievement('metodico', 'Metódico', '🎖️', 'goals', [1, 7, 30], (n) => 'Reach your daily goal $n times'),
  Achievement('feirante', 'Feirante', '🛍️', 'purchases', [1, 5, 10], (n) => 'Buy $n items in the shop'),
];

int tierFor(Achievement a, int v) => a.tiers.where((t) => v >= t).length;
