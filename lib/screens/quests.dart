import 'dart:math';
import 'package:flutter/material.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/mascot_slot.dart';

class QuestsPage extends StatelessWidget {
  const QuestsPage({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          final qs = app.quests;
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text('Daily quests', style: ts(30)),
            const SizedBox(height: 4),
            Text('New quests every day. Finish all three to open the chest.', style: ts(15, color: C.sub, w: FontWeight.w700)),
            const SizedBox(height: 18),
            for (final q in qs) QuestCard(q),
            const _Chest(),
            const SizedBox(height: 18),
            _monthly(),
          ]);
        },
      );

  Widget _monthly() {
    final n = min(app.qMonthCount, monthlyTarget), done = app.monthlyBadgeEarned;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AppIcon(done ? Ic.medal : Ic.calendar, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Monthly challenge', style: ts(18)),
              Text(done ? 'Badge earned this month!' : 'Complete $monthlyTarget quests: +$monthlyGems gems and a badge', style: ts(13, color: C.sub, w: FontWeight.w700)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        _bar(n / monthlyTarget, C.blue),
        const SizedBox(height: 4),
        Text('$n / $monthlyTarget', style: ts(13, color: C.sub)),
      ]),
    );
  }
}

Widget _bar(double v, Color c) => ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: v.clamp(0, 1)),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (_, p, _) => LinearProgressIndicator(value: p, minHeight: 14, backgroundColor: C.locked, color: c),
      ),
    );

class QuestCard extends StatelessWidget {
  final Quest q;
  const QuestCard(this.q, {super.key});
  @override
  Widget build(BuildContext context) {
    final done = app.questDone(q), claimed = app.questClaimed(q);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.card, border: Border.all(color: done ? C.green : C.line, width: 2), borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          AppIcon(q.icon, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q.title, style: ts(17)),
              const SizedBox(height: 8),
              _bar(app.questProgress(q) / q.target, C.green),
              const SizedBox(height: 2),
              Text('${app.questProgress(q)} / ${q.target}', style: ts(12, color: C.sub)),
            ]),
          ),
          const SizedBox(width: 12),
          if (claimed)
            const Icon(Icons.check_circle_rounded, color: C.green, size: 34)
          else
            Chunky(
              color: done ? C.yellow : C.locked,
              edge: done ? C.yellowD : C.lineD,
              depth: 4,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              onTap: done ? () { Sfx.match(); app.claimQuest(q); } : null,
              child: Column(mainAxisSize: MainAxisSize.min, children: [if (done) Text('CLAIM', style: ts(13, color: Colors.white)), gemLabel('${q.gems}', size: 14, color: done ? Colors.white : C.sub)]),
            ),
        ]),
      ),
    );
  }
}

class _Chest extends StatefulWidget {
  const _Chest();
  @override
  State<_Chest> createState() => _ChestState();
}

class _ChestState extends State<_Chest> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  bool opening = false;
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    setState(() => opening = true);
    await c.forward(from: 0);
    final g = app.openChest();
    Sfx.lessonComplete();
    if (!mounted) return;
    setState(() => opening = false);
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 800),
              curve: Curves.elasticOut,
              builder: (_, t, _) => Transform.scale(scale: t, child: const MascotSlot(mood: MascotMood.cheer, size: 120)),
            ),
            Text('Baú aberto!', style: ts(24)),
            const SizedBox(height: 8),
            gemChip(g, size: 30),
            const SizedBox(height: 16),
            BigButton('COLLECT', onTap: () => Navigator.pop(ctx)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = app.chestReady, opened = app.chestOpened;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: ready ? C.yellowL : C.card, border: Border.all(color: ready ? C.yellow : C.line, width: 2), borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        AnimatedBuilder(
          animation: c,
          builder: (_, _) {
            final t = c.value;
            return Transform.rotate(
              angle: sin(t * 28) * .25 * (1 - t),
              child: Transform.scale(scale: 1 + .5 * sin(t * pi), child: AppIcon(opened || opening && t > .85 ? Ic.chestOpen : Ic.chest, size: 56)),
            );
          },
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Quest chest', style: ts(18)),
            Text(opened ? 'Opened today. Come back tomorrow!' : ready ? 'All quests done. Open it!' : 'Finish all 3 quests to unlock', style: ts(13, color: C.sub, w: FontWeight.w700)),
          ]),
        ),
        if (ready && !opening) Chunky(color: C.yellow, edge: C.yellowD, depth: 4, onTap: _open, child: Text('OPEN', style: ts(14, color: Colors.white))),
      ]),
    );
  }
}
