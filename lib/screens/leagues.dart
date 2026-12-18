import 'dart:async';
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/mascot_slot.dart';

class LeaguesPage extends StatefulWidget {
  const LeaguesPage({super.key});
  @override
  State<LeaguesPage> createState() => _LeaguesPageState();
}

class _LeaguesPageState extends State<LeaguesPage> {
  static const rowH = 62.0;
  final sc = ScrollController();
  Timer? t;
  @override
  void initState() {
    super.initState();
    sc.addListener(() => setState(() {}));
    t = Timer.periodic(const Duration(seconds: 30), (_) => mounted ? setState(() {}) : null); // bots keep earning
  }

  @override
  void dispose() {
    t?.cancel();
    sc.dispose();
    super.dispose();
  }

  String _left() {
    final d = app.nextWeekStart.difference(app.now);
    return d.inDays > 0 ? '${d.inDays}d ${d.inHours % 24}h' : '${d.inHours}h ${d.inMinutes % 60}m';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          final rows = app.board, me = rows.indexWhere((r) => r.me), lg = app.league;
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(children: [
                Container(
                  width: 64, height: 64, alignment: Alignment.center,
                  decoration: BoxDecoration(color: lg.color.withValues(alpha: .2), shape: BoxShape.circle, border: Border.all(color: lg.color, width: 3)),
                  child: Text(lg.emoji, style: const TextStyle(fontSize: 32)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Liga ${lg.name}', style: ts(24, color: lg.color)),
                    Text('Top $promoteTop move up. Ends in ${_left()}', style: ts(13, color: C.sub, w: FontWeight.w700)),
                  ]),
                ),
                Column(children: [Text('${app.weekXp}', style: ts(22, color: C.yellowD)), Text('XP this week', style: ts(11, color: C.sub))]),
              ]),
            ),
            Expanded(
              child: LayoutBuilder(builder: (_, box) {
                final off = sc.hasClients ? sc.offset : 0.0;
                final visible = me * rowH >= off && (me + 1) * rowH <= off + box.maxHeight;
                return Stack(children: [
                  ListView.builder(
                    controller: sc,
                    itemExtent: rowH,
                    itemCount: rows.length,
                    padding: EdgeInsets.only(bottom: visible ? 0 : rowH),
                    itemBuilder: (_, i) => _row(rows[i], i),
                  ),
                  if (!visible)
                    Positioned(left: 0, right: 0, bottom: 0, height: rowH, child: Material(elevation: 6, color: C.card, child: _row(rows[me], me, sticky: true))),
                ]);
              }),
            ),
          ]);
        },
      );

  Widget _row(LeagueRow r, int i, {bool sticky = false}) {
    final up = i < promoteTop, down = i >= leagueSize - demoteBottom;
    final zone = up ? C.green : down ? C.red : null;
    return Container(
      height: rowH,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: r.me ? C.blueL : null,
        border: Border(
          left: BorderSide(color: zone ?? Colors.transparent, width: 5),
          bottom: BorderSide(color: C.line),
        ),
      ),
      child: Row(children: [
        SizedBox(width: 34, child: Text('${i + 1}', style: ts(17, color: up ? C.green : down ? C.red : C.sub))),
        r.me
            ? const MascotSlot(size: 38)
            : Container(
                width: 38, height: 38, alignment: Alignment.center,
                decoration: BoxDecoration(color: Color(r.color).withValues(alpha: .25), shape: BoxShape.circle),
                child: Text(r.avatar, style: const TextStyle(fontSize: 22)),
              ),
        const SizedBox(width: 12),
        Expanded(child: Text(r.me ? '${r.name} (you)' : r.name, overflow: TextOverflow.ellipsis, style: ts(16, color: r.me ? C.blue : C.text))),
        if (i == promoteTop - 1 && !sticky) const Text('⬆️ ', style: TextStyle(fontSize: 14)),
        if (i == leagueSize - demoteBottom && !sticky) const Text('⬇️ ', style: TextStyle(fontSize: 14)),
        Text('${r.xp} XP', style: ts(15, color: C.sub)),
      ]),
    );
  }
}
