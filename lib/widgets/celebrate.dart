import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// One-shot confetti burst from the top centre. Put it in a Stack; it ignores touches.
class ConfettiBurst extends StatefulWidget {
  final int count;
  final Duration duration;
  const ConfettiBurst({
    super.key,
    this.count = 70,
    this.duration = const Duration(milliseconds: 1600),
  });
  @override
  State<ConfettiBurst> createState() => _BurstState();
}

class _BurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  // per-particle: vx, vy, spin, size, colour index (all precomputed, nothing allocated per frame)
  late final List<double> _p = () {
    final r = math.Random();
    return [
      for (var i = 0; i < widget.count; i++) ...[
        (r.nextDouble() - .5) * 900,
        -300 - r.nextDouble() * 600,
        (r.nextDouble() - .5) * 20,
        6 + r.nextDouble() * 6,
        r.nextInt(_colors.length).toDouble(),
      ],
    ];
  }();
  static const _colors = [
    C.yellow,
    C.green,
    C.blue,
    Color(0xFFFF6B8B),
    Color(0xFF8E4DDB),
    Color(0xFFFF9600),
  ];

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BurstPainter(_c, _p),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final Animation<double> anim;
  final List<double> p;
  final Paint _paint = Paint();
  _BurstPainter(this.anim, this.p) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value * 1.6; // seconds, roughly
    final fade = (1 - ((anim.value - .7) / .3)).clamp(0.0, 1.0);
    if (fade == 0) return;
    for (var i = 0; i < p.length; i += 5) {
      final x = size.width / 2 + p[i] * t * (1 - t * .15);
      final y = size.height * .25 + p[i + 1] * t + 900 * t * t; // gravity
      final s = p[i + 3];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p[i + 2] * t);
      _paint.color = _BurstState._colors[p[i + 4].toInt()].withValues(
        alpha: fade,
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s, height: s * .5),
        _paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => false; // repaints via the animation listenable
}

/// Small animated pill (e.g. "+5 combo!") that floats up from the top and removes itself.
void showRewardToast(BuildContext context, String text) {
  try {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    late final OverlayEntry e;
    e = OverlayEntry(
      builder: (_) => _RewardPill(text, onDone: () => e.remove()),
    );
    overlay.insert(e);
  } catch (_) {}
}

class _RewardPill extends StatefulWidget {
  final String text;
  final VoidCallback onDone;
  const _RewardPill(this.text, {required this.onDone});
  @override
  State<_RewardPill> createState() => _RewardPillState();
}

class _RewardPillState extends State<_RewardPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1500),
        )
        ..forward().whenComplete(() {
          if (mounted) widget.onDone();
        });

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: const Alignment(0, -.7),
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = _c.value;
          final pop = Curves.elasticOut.transform((t / .3).clamp(0.0, 1.0));
          final out = t > .75 ? 1 - (t - .75) / .25 : 1.0;
          return Opacity(
            opacity: out,
            child: Transform.translate(
              offset: Offset(0, -30 * t),
              child: Transform.scale(scale: pop, child: child),
            ),
          );
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: C.yellow,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(color: C.yellowD, offset: Offset(0, 4)),
              ],
            ),
            child: Text(widget.text, style: ts(18, color: Colors.white)),
          ),
        ),
      ),
    ),
  );
}
