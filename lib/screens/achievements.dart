import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/icons.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Conquistas', style: ts(22))),
        body: ListenableBuilder(
          listenable: app,
          builder: (_, _) {
            final s = app.stats;
            return ListView(padding: const EdgeInsets.all(20), children: [for (final a in achievements) _card(a, s[a.metric] ?? 0)]);
          },
        ),
      );

  Widget _card(Achievement a, int v) {
    final t = tierFor(a, v), maxed = t >= a.tiers.length, next = a.tiers[maxed ? a.tiers.length - 1 : t];
    final prev = t == 0 ? 0 : a.tiers[t - 1];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: C.card, border: Border.all(color: t > 0 ? C.yellow : C.line, width: 2), borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Opacity(opacity: t > 0 ? 1 : .35, child: AppIcon(a.icon, size: 48)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(a.name, style: ts(17))),
              if (t > 0) Text(tierNames[t - 1], style: ts(13, color: C.yellowD)),
            ]),
            Text(a.desc(next), style: ts(13, color: C.sub, w: FontWeight.w700)),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: maxed ? 1 : ((v - prev) / (next - prev)).clamp(0, 1), minHeight: 12, backgroundColor: C.locked, color: maxed ? C.green : C.yellow),
            ),
            const SizedBox(height: 2),
            Text(maxed ? 'Completed' : '${v.clamp(0, next)} / $next', style: ts(12, color: C.sub)),
          ]),
        ),
      ]),
    );
  }
}
