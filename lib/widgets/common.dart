import 'dart:math';
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'chunky.dart';
import 'mascot_slot.dart';

Future<T?> showSheet<T>(BuildContext context, Widget Function(BuildContext) b) =>
    showModalBottomSheet<T>(context: context, isScrollControlled: true, showDragHandle: true, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 20), child: b(c))));

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

/// Circular daily-goal progress ring.
class GoalRing extends StatelessWidget {
  final double value, size;
  final Widget? child;
  const GoalRing({super.key, required this.value, this.size = 56, this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => CustomPaint(
          painter: _Ring(v, value >= 1 ? C.green : C.yellow),
          child: SizedBox(width: size, height: size, child: Center(child: child)),
        ),
      );
}

class _Ring extends CustomPainter {
  final double v;
  final Color color;
  _Ring(this.v, this.color);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(5, 5, s.width - 10, s.height - 10);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = 8..strokeCap = StrokeCap.round;
    c.drawArc(r, 0, 2 * pi, false, p..color = C.locked);
    if (v > 0) c.drawArc(r, -pi / 2, 2 * pi * v, false, p..color = color);
  }

  @override
  bool shouldRepaint(_Ring o) => o.v != v || o.color != color;
}

/// Falling confetti, runs once on mount.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..forward();
  final parts = List.generate(70, (i) {
    final r = Random(i);
    return (r.nextDouble(), r.nextDouble() * .4, .5 + r.nextDouble(), Color.lerp(C.yellow, [C.blue, C.green, C.red, C.yellow][i % 4], .8)!, r.nextDouble() * 6);
  });
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: c,
          builder: (_, _) => CustomPaint(painter: _ConfettiPainter(parts, c.value), size: Size.infinite),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  final List<(double, double, double, Color, double)> parts;
  final double t;
  _ConfettiPainter(this.parts, this.t);
  @override
  void paint(Canvas c, Size s) {
    for (final (x, delay, speed, color, ph) in parts) {
      final tt = ((t - delay) * speed).clamp(0.0, 1.0);
      if (tt <= 0 || tt >= 1) continue;
      final px = x * s.width + sin(tt * 8 + ph) * 24, py = -20 + tt * (s.height + 40);
      c.save();
      c.translate(px, py);
      c.rotate(tt * 10 + ph);
      c.drawRect(const Rect.fromLTWH(-5, -3, 10, 6), Paint()..color = color.withValues(alpha: 1 - tt * .5));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.t != t;
}

Widget gemChip(int n, {double size = 19}) => Row(mainAxisSize: MainAxisSize.min, children: [
      Text('💎', style: TextStyle(fontSize: size)),
      const SizedBox(width: 3),
      Text('$n', style: ts(size, color: const Color(0xFF1CA3D9))),
    ]);

/// Out-of-hearts / hearts sheet: wait, refill with gems, or practise for a heart.
/// [onPractice] is called after the sheet closes when the user picks practice.
Future<void> showHeartsSheet(BuildContext context, {VoidCallback? onPractice}) {
  return showSheet(context, (ctx) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          final h = app.hearts, full = h >= maxHearts;
          return Column(mainAxisSize: MainAxisSize.min, children: [
            MascotSlot(mood: h == 0 ? MascotMood.sad : MascotMood.happy, size: 90),
            Text(h == 0 ? 'Sem corações' : '❤️ $h / $maxHearts', style: ts(26, color: C.red)),
            const SizedBox(height: 6),
            Text(
              app.unlimitedHearts ? 'Unlimited hearts is on (Settings).'
                  : full ? 'Hearts are full!' : 'You get 1 heart every 30 minutes. Next in ${app.nextHeartIn.inMinutes + 1} min.',
              textAlign: TextAlign.center, style: ts(16, color: C.sub, w: FontWeight.w700),
            ),
            const SizedBox(height: 18),
            if (!full && !app.unlimitedHearts) ...[
              BigButton('REFILL  💎 $heartRefillCost', color: C.blue, edge: C.blueD, onTap: app.gems < heartRefillCost ? null : () {
                final e = app.buyHeartRefill();
                if (e != null) toast(ctx, e);
              }),
              const SizedBox(height: 10),
              BigButton('PRACTICE TO EARN A HEART', color: C.green, edge: C.greenD, onTap: () {
                Navigator.pop(ctx);
                onPractice?.call();
              }),
            ],
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(h == 0 ? 'WAIT FOR A HEART' : 'CLOSE', style: ts(15, color: C.sub))),
          ]);
        },
      ));
}
