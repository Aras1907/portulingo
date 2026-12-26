import 'dart:math';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'icons.dart';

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

Widget gemChip(int n, {double size = 19}) => gemLabel('$n', size: size, color: const Color(0xFF1CA3D9));

Widget gemLabel(String t, {double size = 14, Color? color}) => Row(mainAxisSize: MainAxisSize.min, children: [
      AppIcon(Ic.gem, size: size * 1.2),
      SizedBox(width: size * .25),
      Text(t, style: ts(size, color: color)),
    ]);
