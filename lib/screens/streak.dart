import 'package:flutter/material.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/mascot_slot.dart';

class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key});
  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  late DateTime month = DateTime(app.now.year, app.now.month);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: C.bg, title: Text('Streak', style: ts(20)), scrolledUnderElevation: 0),
        body: ListenableBuilder(
          listenable: app,
          builder: (_, _) => ListView(padding: const EdgeInsets.all(20), children: [
            const Center(child: AppIcon(Ic.flame, size: 96)),
            Center(child: Text('${app.streak}', style: ts(56, color: const Color(0xFFE0762B)))),
            Center(child: Text(app.streak == 1 ? 'day streak' : 'day streak', style: ts(18, color: C.sub))),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: _tile(Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                GoalRing(value: app.todayXp / app.dailyGoal, size: 54, child: Text('${app.todayXp}', style: ts(13))),
                const SizedBox(width: 10),
                Flexible(child: Text('of ${app.dailyGoal} XP\ntoday', style: ts(13, color: C.sub))),
              ]))),
              const SizedBox(width: 10),
              Expanded(child: _tile(Column(children: [
                Row(mainAxisSize: MainAxisSize.min, children: [const AppIcon(Ic.freeze, size: 24), const SizedBox(width: 6), Text('${app.freezes}/$maxFreezes', style: ts(20, color: const Color(0xFF1CA3D9)))]),
                Text(app.freezes < maxFreezes && app.streak > 0 ? (app.streak % 7 == 6 ? 'free one in 1 day' : 'free one in ${7 - app.streak % 7} days') : 'streak freezes', style: ts(12, color: C.sub)),
              ]))),
            ]),
            const SizedBox(height: 12),
            if (app.canRepair && app.streak < app.lostStreak)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Chunky(
                  color: C.blue, edge: C.blueD, width: double.infinity,
                  onTap: app.gems < repairCost ? null : () {
                    final e = app.repairStreak();
                    if (e != null) toast(context, e);
                  },
                  child: Text('REPAIR ${app.lostStreak}-DAY STREAK: $repairCost GEMS', style: ts(15, color: Colors.white)),
                ),
              ),
            if (app.freezes < maxFreezes)
              BigButton('STREAK FREEZE: $freezeCost GEMS', color: C.blue, edge: C.blueD, onTap: app.gems < freezeCost ? null : () {
                final e = app.buyFreeze();
                if (e != null) toast(context, e);
              }),
            const SizedBox(height: 18),
            _calendar(),
          ]),
        ),
      );

  Widget _tile(Widget child) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(16)),
        child: child,
      );

  Widget _calendar() {
    const mn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final first = DateTime(month.year, month.month), len = DateTime(month.year, month.month + 1, 0).day, lead = first.weekday - 1;
    final today = dayKey(app.now);
    final canNext = DateTime(month.year, month.month + 1).isBefore(DateTime(app.now.year, app.now.month + 1));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Row(children: [
          IconButton(onPressed: () => setState(() => month = DateTime(month.year, month.month - 1)), icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Center(child: Text('${mn[month.month - 1]} ${month.year}', style: ts(18)))),
          IconButton(onPressed: canNext ? () => setState(() => month = DateTime(month.year, month.month + 1)) : null, icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        Row(children: [for (final d in 'MTWTFSS'.split('')) Expanded(child: Center(child: Text(d, style: ts(13, color: C.sub))))]),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < lead; i++) const SizedBox(),
            for (var d = 1; d <= len; d++)
              Builder(builder: (_) {
                final k = dayKey(DateTime(month.year, month.month, d));
                final active = (app.daily[k] ?? 0) > 0, ice = app.frozen.contains(k);
                return Container(
                  margin: const EdgeInsets.all(3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? C.yellow : ice ? const Color(0xFFBFE6F7) : null,
                    border: k == today ? Border.all(color: C.blue, width: 2) : null,
                  ),
                  child: active || ice
                      ? AppIcon(active ? Ic.flame : Ic.freeze, size: 22)
                      : Text('$d', style: ts(14, color: C.sub, w: FontWeight.w700)),
                );
              }),
          ],
        ),
      ]),
    );
  }
}

/// Full-screen celebration for streak milestones (3/7/14/30/50/100/365).
class StreakCelebration extends StatefulWidget {
  final int days;
  const StreakCelebration({super.key, required this.days});
  @override
  State<StreakCelebration> createState() => _StreakCelebrationState();
}

class _StreakCelebrationState extends State<StreakCelebration> {
  int get days => widget.days;
  @override
  void initState() {
    super.initState();
    Sfx.streak();
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const MascotSlot(mood: MascotMood.cheer, size: 140),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.elasticOut,
            builder: (_, t, _) => Transform.scale(scale: t, child: Column(children: [
              const AppIcon(Ic.flame, size: 110),
              Text('$days', style: ts(72, color: const Color(0xFFE0762B))),
            ])),
          ),
          Text('day streak!', style: ts(28, color: const Color(0xFFE0762B))),
          const SizedBox(height: 8),
          Text('Que sequência! Keep it going.', style: ts(16, color: C.sub, w: FontWeight.w700)),
        ]),
        const Positioned.fill(child: Confetti()),
      ]);
}
