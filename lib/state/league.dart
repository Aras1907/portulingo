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

/// One row of the weekly leaderboard. Emails are never part of it.
class LeagueEntry {
  final String name, avatar;
  final int xp;
  final bool me;
  const LeagueEntry(this.name, this.avatar, this.xp, {this.me = false});
}

class LeagueLastResult {
  final int tier, rank;
  final String change; // promoted | demoted | stayed
  const LeagueLastResult(this.tier, this.rank, this.change);
}

class LeagueData {
  final int tier, promoteTop, demoteBottom;
  final DateTime endsAt;
  final List<LeagueEntry> rows;
  final LeagueLastResult? lastResult;
  const LeagueData({required this.tier, required this.endsAt, this.promoteTop = promoteCount, this.demoteBottom = demoteCount, required this.rows, this.lastResult});
}

const promoteCount = 7, demoteCount = 5, maxTier = 9;

/// League weeks start Monday 00:00 UTC.
DateTime weekStartOf(DateTime t) {
  final u = t.toUtc();
  return DateTime.utc(u.year, u.month, u.day).subtract(Duration(days: u.weekday - 1));
}

/// Closes one finished week for a player with XP who finished at [rank] (1-based) of [n] active players.
(int tier, String change) closeWeek(int tier, int rank, int n) {
  final i = rank - 1;
  if (i < promoteCount && tier < maxTier) return (tier + 1, 'promoted');
  if (n > promoteCount + demoteCount && i >= n - demoteCount && tier > 0) return (tier - 1, 'demoted');
  return (tier, 'stayed');
}
