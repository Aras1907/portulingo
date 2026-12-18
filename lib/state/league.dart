import 'dart:math';
import 'package:flutter/material.dart';

class LeagueDef {
  final String name, emoji;
  final Color color;
  const LeagueDef(this.name, this.emoji, this.color);
}

const leagueDefs = [
  LeagueDef('Azulejo', '🔷', Color(0xFF3B82C4)),
  LeagueDef('Cortiça', '🟤', Color(0xFFB07A4B)),
  LeagueDef('Sardinha', '🐟', Color(0xFF5E8FA8)),
  LeagueDef('Andorinha', '🕊️', Color(0xFF4FA3A5)),
  LeagueDef('Cerâmica', '🏺', Color(0xFFD9703A)),
  LeagueDef('Filigrana', '🪢', Color(0xFFB8943B)),
  LeagueDef('Prata', '🥈', Color(0xFF8E9AAF)),
  LeagueDef('Ouro', '🥇', Color(0xFFE0A800)),
  LeagueDef('Diamante', '💎', Color(0xFF2DB7E8)),
  LeagueDef('Lenda', '👑', Color(0xFF8E4FD6)),
];

const leagueSize = 30, promoteTop = 7, demoteBottom = 5;

class LeagueRow {
  final String name, avatar;
  final int color, xp;
  final bool me;
  const LeagueRow(this.name, this.avatar, this.color, this.xp, {this.me = false});
}

DateTime weekStartOf(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

const _first = ['Inês', 'Tiago', 'Beatriz', 'Rui', 'Joana', 'Duarte', 'Matilde', 'Gonçalo', 'Leonor', 'Diogo', 'Mariana', 'Afonso',
  'Carolina', 'Miguel', 'Sofia', 'Rodrigo', 'Catarina', 'Tomás', 'Margarida', 'Pedro', 'Filipa', 'Nuno', 'Ana', 'João', 'Rita',
  'André', 'Teresa', 'Vasco', 'Madalena', 'Bruno', 'Lara', 'Simão', 'Alice', 'Henrique', 'Francisca', 'Xavier'];
const _last = ['Silva', 'Santos', 'Ferreira', 'Pereira', 'Oliveira', 'Costa', 'Rodrigues', 'Martins', 'Sousa', 'Gomes', 'Lopes', 'Marques', 'Almeida'];
const _avatars = ['🦊', '🐙', '🦉', '🐢', '🦄', '🐼', '🦁', '🐸', '🐧', '🦋', '🐝', '🐳', '🐯', '🦔'];
const _colors = [0xFF1F6FDB, 0xFF2FB36B, 0xFFE5484D, 0xFFFFC53D, 0xFF8E4FD6, 0xFF0E9F9A, 0xFFE0762B, 0xFFD6478F];

/// Weekly leaderboard; bots earn XP day by day, with the current day ramping from 08:00 to 23:00.
List<LeagueRow> leaderboard({required int tier, required DateTime weekStart, required DateTime at, required String userName, required int userXp, String userAvatar = ''}) {
  final seed = weekStart.year * 1000 + weekStart.month * 50 + weekStart.day + tier * 7919;
  final names = List.of(_first)..shuffle(Random(seed));
  final elapsed = at.difference(weekStart);
  final fullDays = elapsed.inDays.clamp(0, 7);
  final frac = fullDays >= 7 ? 0.0 : ((elapsed.inMinutes % 1440) / 60 - 8) / 15;
  final rows = <LeagueRow>[];
  for (var i = 0; i < leagueSize - 1; i++) {
    final r = Random(seed * 31 + i);
    final activity = pow(r.nextDouble(), 1.6) * 1.6 + .15;
    final base = (30 + tier * 12) * activity;
    var xp = 0.0;
    for (var d = 0; d < 7; d++) {
      final today = r.nextDouble() < .15 ? 0.0 : base * (.4 + r.nextDouble() * 1.2);
      if (d < fullDays) {
        xp += today;
      } else if (d == fullDays) {
        xp += today * frac.clamp(0.0, 1.0);
      }
    }
    rows.add(LeagueRow('${names[i % names.length]} ${_last[r.nextInt(_last.length)][0]}.', _avatars[r.nextInt(_avatars.length)],
        _colors[r.nextInt(_colors.length)], xp.round()));
  }
  rows.add(LeagueRow(userName, userAvatar, 0, userXp, me: true));
  // Stable: ties put the user below bots.
  rows.sort((a, b) => b.xp != a.xp ? b.xp - a.xp : (a.me ? 1 : b.me ? -1 : a.name.compareTo(b.name)));
  return rows;
}

class WeekResult {
  final int rank, oldTier, newTier, gems, xp;
  const WeekResult(this.rank, this.oldTier, this.newTier, this.gems, this.xp);
  bool get promoted => newTier > oldTier;
  bool get demoted => newTier < oldTier;
}

WeekResult resolveWeek({required int tier, required DateTime weekStart, required int userXp}) {
  final rows = leaderboard(tier: tier, weekStart: weekStart, at: weekStart.add(const Duration(days: 7)), userName: 'me', userXp: userXp);
  final rank = rows.indexWhere((r) => r.me) + 1;
  var t = tier;
  if (userXp > 0 && rank <= promoteTop && tier < leagueDefs.length - 1) t++;
  if (rank > leagueSize - demoteBottom && tier > 0) t--;
  final gems = userXp == 0 ? 0 : rank == 1 ? 60 : rank == 2 ? 40 : rank == 3 ? 30 : rank <= promoteTop ? 20 : 10;
  return WeekResult(rank, tier, t, gems, userXp);
}
