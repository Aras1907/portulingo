import 'dart:async';

import 'package:flutter/material.dart';

import '../characters/characters.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/celebrate.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import 'home.dart';
import 'streak.dart';

/// Post-lesson flow: stats, then streak, daily goal, quests and league (each only if relevant).
class CompleteScreen extends StatefulWidget {
  final LessonResult result;
  final String?
  headline; // overrides "Lição completa!" (unit review, legendary, jump)
  final bool legendary;
  const CompleteScreen({
    super.key,
    required this.result,
    this.headline,
    this.legendary = false,
  });
  @override
  State<CompleteScreen> createState() => _CompleteScreenState();
}

class _CompleteScreenState extends State<CompleteScreen> {
  int step = 0;

  @override
  void initState() {
    super.initState();
    Sfx.lessonComplete();
    // the achievement chime lands on the peak, as the stats finish popping in
    _peak = Timer(const Duration(milliseconds: 650), Sfx.achievement);
  }

  Timer? _peak;
  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void dispose() {
    _peak?.cancel();
    super.dispose();
  }

  LessonResult get r => widget.result;
  late final steps = <Widget Function()>[
    _stats,
    if (r.streakIncreased)
      r.milestone != null
          ? () => StreakCelebration(days: r.milestone!)
          : _streak,
    if (r.goalReached) _goal,
    if (r.quests.any((c) => c.after != c.before && c.before < c.quest.target))
      _quests,
  ];

  Future<void> _next() async {
    if (step + 1 < steps.length) {
      step++;
      if (r.streakIncreased && step == 1) Sfx.streak();
      return setState(() {});
    }
    while (app.pendingAch.isNotEmpty && mounted) {
      await showAchievementUnlocks(context, app.takeAchievements());
    }
    if (mounted) Navigator.pop(context);
  }

  Widget _pop(Widget child, {int ms = 700}) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: _still ? Duration.zero : Duration(milliseconds: ms),
    curve: Curves.elasticOut,
    builder: (_, t, _) => Transform.scale(scale: t.clamp(0, 1.3), child: child),
  );

  Widget _stat(
    String label,
    int value,
    String suffix,
    Color c,
    Color d,
    int delayMs,
  ) => Expanded(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _still
          ? Duration.zero
          : Duration(milliseconds: 500 + delayMs * 2),
      curve: Curves.easeOutBack,
      builder: (_, t, _) => Transform.scale(
        scale: t.clamp(0, 1.1),
        child: Container(
          decoration: BoxDecoration(
            color: d,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(2),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(label, style: ts(12, color: Colors.white)),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${(value * t.clamp(0, 1)).round()}$suffix',
                  textAlign: TextAlign.center,
                  style: ts(24, color: c),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _stats() {
    final mm = r.seconds ~/ 60, ss = r.seconds % 60;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _pop(
          widget.legendary
              ? const AppIcon(Ic.trophy, size: 120)
              : CharacterView(Cast.galo, mood: Mood.celebrate, size: 130),
          ms: 900,
        ),
        const SizedBox(height: 12),
        Text(
          widget.headline ?? 'Lição completa!',
          style: ts(
            30,
            color: widget.legendary ? const Color(0xFF8E4DDB) : C.yellowD,
          ),
        ),
        Text(
          r.accuracy == 100
              ? 'Perfeito! Zero mistakes.'
              : 'Muito bem! The ones you missed will come back.',
          textAlign: TextAlign.center,
          style: ts(16, color: C.sub, w: FontWeight.w700),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            _stat('TOTAL XP', r.xp, '', C.yellowD, C.yellow, 0),
            const SizedBox(width: 10),
            _stat('ACCURACY', r.accuracy, '%', C.green, C.greenD, 150),
            const SizedBox(width: 10),
            _stat(
              'TIME',
              mm,
              ':${ss.toString().padLeft(2, '0')}',
              C.blue,
              C.blueD,
              300,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            if (r.recalled > 0) _chip(Ic.brain, r.recalled == 1 ? '1 word remembered' : '${r.recalled} words remembered'),
            if (r.perfectBonus > 0) _chip(Ic.target, 'Perfect +${r.perfectBonus}'),
            if (r.comboBonus > 0) _chip(Ic.flame, 'Combo +${r.comboBonus}'),
            if (r.boosted) _chip(Ic.bolt, 'Double XP'),
            if (r.freezeEarned) _chip(Ic.freeze, 'Free day off earned'),
            _chip(Ic.gem, '+${r.gems}'),
          ],
        ),
      ],
    );
  }

  Widget _chip(Ic icon, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: C.card,
      border: Border.all(color: C.line, width: 2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [AppIcon(icon, size: 20), const SizedBox(width: 6), Text(t, style: ts(14))]),
  );

  Widget _streak() {
    final today = DateTime.now();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _pop(const AppIcon(Ic.flame, size: 140)),
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: r.streak - 1, end: r.streak),
          duration: const Duration(milliseconds: 900),
          builder: (_, v, _) =>
              Text('$v', style: ts(64, color: const Color(0xFFE0762B))),
        ),
        Text('day streak!', style: ts(26, color: const Color(0xFFE0762B))),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 6; i >= 0; i--)
              Builder(
                builder: (_) {
                  final d = today.subtract(Duration(days: i));
                  final on =
                      (app.daily[dayKey(d)] ?? 0) > 0 ||
                      app.frozen.contains(dayKey(d));
                  return Container(
                    margin: const EdgeInsets.all(4),
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? C.yellow : C.locked,
                    ),
                    child: on ? const AppIcon(Ic.flame, size: 22) : null,
                  );
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _goal() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      GoalRing(
        value: 1,
        size: 150,
        child: const AppIcon(Ic.target, size: 72),
      ),
      const SizedBox(height: 20),
      Text('Meta diária atingida!', style: ts(28, color: C.green)),
      const SizedBox(height: 6),
      Text(
        '${app.todayXp} / ${app.dailyGoal} XP today · +5 gems',
        style: ts(16, color: C.sub, w: FontWeight.w700),
      ),
    ],
  );

  Widget _quests() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text('Quest progress', style: ts(26)),
      const SizedBox(height: 18),
      for (final c in r.quests.where((c) => c.before < c.quest.target))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: C.card,
              border: Border.all(
                color: c.justCompleted ? C.green : C.line,
                width: 2,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                AppIcon(c.quest.icon, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.quest.title, style: ts(15)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: c.before / c.quest.target,
                            end: (c.after / c.quest.target).clamp(0, 1),
                          ),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, _) => LinearProgressIndicator(
                            value: v,
                            minHeight: 12,
                            backgroundColor: C.locked,
                            color: C.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (c.justCompleted)
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(Icons.check_circle_rounded, color: C.green, size: 28),
                  ),
              ],
            ),
          ),
        ),
      if (r.monthlyBadge)
        Text(
          'Monthly challenge complete! +$monthlyGems gems',
          style: ts(16, color: C.yellowD),
        ),
      const SizedBox(height: 4),
      Text(
        'Claim rewards in the Quests tab.',
        style: ts(14, color: C.sub, w: FontWeight.w700),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(.2, 0),
                          end: Offset.zero,
                        ).animate(a),
                        child: c,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(step),
                      child: steps[step](),
                    ),
                  ),
                ),
                BigButton('CONTINUE', onTap: _next),
              ],
            ),
          ),
        ),
        if (step == 0) const Positioned.fill(child: ConfettiBurst()),
      ],
    ),
  );
}
