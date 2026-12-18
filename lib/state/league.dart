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

/// One row of the real weekly leaderboard (GET /v1/league). Emails are never part of it.
class LeagueEntry {
  final String name, avatar;
  final int xp;
  final bool me;
  const LeagueEntry(this.name, this.avatar, this.xp, {this.me = false});
  factory LeagueEntry.fromJson(Map<String, dynamic> j) =>
      LeagueEntry('${j['displayName'] ?? ''}', '${j['avatar'] ?? ''}', (j['weeklyXp'] as num?)?.toInt() ?? 0, me: j['me'] == true);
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
  const LeagueData({required this.tier, required this.endsAt, required this.promoteTop, required this.demoteBottom, required this.rows, this.lastResult});

  factory LeagueData.fromJson(Map<String, dynamic> j) {
    final lr = j['lastResult'];
    return LeagueData(
      tier: ((j['tier'] as num?)?.toInt() ?? 0).clamp(0, leagueDefs.length - 1),
      endsAt: DateTime.parse(j['endsAt'] as String),
      promoteTop: (j['promoteTop'] as num?)?.toInt() ?? 7,
      demoteBottom: (j['demoteBottom'] as num?)?.toInt() ?? 5,
      rows: [for (final r in (j['rows'] as List? ?? const [])) LeagueEntry.fromJson(r as Map<String, dynamic>)],
      lastResult: lr is Map<String, dynamic>
          ? LeagueLastResult(((lr['tier'] as num?)?.toInt() ?? 0).clamp(0, leagueDefs.length - 1), (lr['rank'] as num?)?.toInt() ?? 0, '${lr['change']}')
          : null,
    );
  }
}
