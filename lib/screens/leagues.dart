import 'package:flutter/material.dart';
import '../net/api.dart';
import '../state/account.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/icons.dart';
import 'auth.dart';

class LeaguesPage extends StatefulWidget {
  const LeaguesPage({super.key});
  @override
  State<LeaguesPage> createState() => _LeaguesPageState();
}

class _LeaguesPageState extends State<LeaguesPage> {
  static const rowH = 62.0;
  LeagueData? data;
  String? error;
  bool loading = false;
  bool? _wasIn;

  @override
  void initState() {
    super.initState();
    account.addListener(_onAccount);
    _onAccount();
  }

  @override
  void dispose() {
    account.removeListener(_onAccount);
    super.dispose();
  }

  void _onAccount() {
    if (_wasIn == account.signedIn) return;
    _wasIn = account.signedIn;
    if (account.signedIn) {
      _load();
    } else if (mounted) {
      setState(() { data = null; error = null; });
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() { loading = true; error = null; });
    try {
      final d = await account.league();
      if (mounted) setState(() => data = d);
      if (app.leagueTier != d.tier) app.update(() => app.leagueTier = d.tier);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.isNetwork ? "Can't reach the server right now." : e.friendly);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _left(DateTime end) {
    final d = end.difference(DateTime.now().toUtc());
    if (d.isNegative) return 'a moment';
    return d.inDays > 0 ? '${d.inDays}d ${d.inHours % 24}h' : '${d.inHours}h ${d.inMinutes % 60}m';
  }

  /// Your week against your own last week, which you can beat whatever the others do.
  String? _ownWeek() {
    final start = weekStartOf(DateTime.now());
    final now = weekXpOf(app.daily, start), before = weekXpOf(app.daily, start.subtract(const Duration(days: 7)));
    if (before == 0) return null;
    return now >= before ? 'You beat your own last week ($before XP)' : '${before - now} XP to match your last week';
  }

  Widget _msg(Ic icon, String title, String body, List<Widget> actions) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AppIcon(icon, size: 80),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: ts(22)),
            const SizedBox(height: 8),
            Text(body, textAlign: TextAlign.center, style: ts(15, color: C.sub, w: FontWeight.w700, h: 1.4)),
            const SizedBox(height: 20),
            ...actions,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: account,
        builder: (_, _) {
          if (!account.signedIn) {
            return _msg(Ic.trophy, 'Compete in weekly leagues', 'Leagues need a free account so you can climb the ranks against other learners. Everything else works without one.', [
              BigButton('CREATE ACCOUNT', onTap: () => Navigator.push(context, slideUp(const AuthScreen()))),
              const SizedBox(height: 10),
              SocialButtons(onSignedIn: () {}),
              TextButton(onPressed: () => Navigator.push(context, slideUp(const AuthScreen(signIn: true))), child: Text('I ALREADY HAVE AN ACCOUNT', style: ts(14, color: C.blue))),
            ]);
          }
          final d = data;
          if (d == null) {
            return error != null
                ? _msg(Ic.cloud, 'Leagues are unavailable', error!, [BigButton('TRY AGAIN', color: C.blue, edge: C.blueD, onTap: loading ? null : _load)])
                : const Center(child: CircularProgressIndicator());
          }
          return _board(d);
        },
      );

  Widget _board(LeagueData d) {
    final lg = leagueDefs[d.tier], rows = d.rows, last = d.lastResult;
    final me = rows.where((r) => r.me).firstOrNull;
    final demoteOn = d.tier > 0 && rows.length > d.promoteTop + d.demoteBottom;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Row(children: [
          LeagueBadge(d.tier, lg.color, size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Liga ${lg.name}', style: ts(24, color: lg.color)),
              Text('Top ${d.promoteTop} move up. Ends in ${_left(d.endsAt)}', style: ts(13, color: C.sub, w: FontWeight.w700)),
              if (_ownWeek() case final t?) Text(t, style: ts(13, color: C.greenD, w: FontWeight.w800)),
            ]),
          ),
          Column(children: [Text('${me?.xp ?? 0}', style: ts(22, color: C.yellowD)), Text('XP this week', style: ts(11, color: C.sub))]),
        ]),
      ),
      if (last != null)
        Container(
          width: double.infinity, margin: const EdgeInsets.fromLTRB(20, 0, 20, 8), padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: last.change == 'promoted' ? C.greenL : last.change == 'demoted' ? C.redL : C.blueL, borderRadius: BorderRadius.circular(12)),
          child: Text(
            'Last week: #${last.rank} in ${leagueDefs[last.tier].name} - ${last.change == 'promoted' ? 'promoted!' : last.change == 'demoted' ? 'moved down' : 'you stayed'}',
            textAlign: TextAlign.center, style: ts(14),
          ),
        ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemExtent: rowH,
            itemCount: rows.length,
            itemBuilder: (_, i) {
              final up = d.tier < leagueDefs.length - 1 && rows[i].xp > 0 && i < d.promoteTop;
              final down = demoteOn && i >= rows.length - d.demoteBottom;
              return _row(rows[i], i, up, down, marker: i == d.promoteTop - 1 && up ? Icons.arrow_upward_rounded : i == rows.length - d.demoteBottom && down ? Icons.arrow_downward_rounded : null);
            },
          ),
        ),
      ),
    ]);
  }

  Widget _row(LeagueEntry r, int i, bool up, bool down, {IconData? marker}) => Container(
        height: rowH,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: r.me ? C.blueL : null,
          border: Border(left: BorderSide(color: up ? C.green : down ? C.red : Colors.transparent, width: 5), bottom: BorderSide(color: C.line)),
        ),
        child: Row(children: [
          SizedBox(width: 34, child: Text('${i + 1}', style: ts(17, color: up ? C.green : down ? C.red : C.sub))),
          Container(
            width: 38, height: 38, alignment: Alignment.center,
            decoration: BoxDecoration(color: C.locked, shape: BoxShape.circle),
            child: Text(r.avatar.isEmpty ? '🙂' : r.avatar, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(r.me ? '${r.name} (you)' : r.name, overflow: TextOverflow.ellipsis, style: ts(16, color: r.me ? C.blue : C.text))),
          if (marker != null) Icon(marker, size: 18, color: up ? C.green : C.red),
          Text('${r.xp} XP', style: ts(15, color: C.sub)),
        ]),
      );
}
