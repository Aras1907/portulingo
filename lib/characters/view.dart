import 'package:flutter/material.dart';

import 'cast.dart';
import 'painter.dart';

class CharacterView extends StatefulWidget {
  const CharacterView(this.cast, {this.mood = Mood.idle, this.size = 120, super.key});

  final Cast cast;
  final Mood mood;
  final double size;

  @override
  State<CharacterView> createState() => _CharacterViewState();
}

class _CharacterViewState extends State<CharacterView> with SingleTickerProviderStateMixin {
  // Characters move for a moment and then rest. A loop that never ends redraws the screen 60 times a second
  // for as long as the app is open, which is what made laptops and phones warm.
  late final AnimationController _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  int get _loops => switch (widget.mood) { Mood.talking => 20, Mood.celebrate => 3, _ => 2 };

  void _play() => _ctrl.repeat(count: _loops);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _ctrl.value = 0;
    } else if (_ctrl.value == 0 && !_ctrl.isAnimating) {
      _play();
    }
  }

  @override
  void didUpdateWidget(CharacterView old) {
    super.didUpdateWidget(old);
    if (old.mood == widget.mood && old.cast == widget.cast) return;
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) _play();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.cast.displayName,
      image: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: CharacterPainter(widget.cast, widget.mood, _ctrl),
        ),
      ),
    );
  }
}

class SpeechBubble extends StatelessWidget {
  const SpeechBubble({required this.child, this.tailLeft = true, super.key});

  final Widget child;
  final bool tailLeft;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BubblePainter(tailLeft),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Color(0xFF23304A), fontSize: 16, fontWeight: FontWeight.w600, height: 1.3),
          child: child,
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.tailLeft);
  final bool tailLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromLTRBR(1.5, 1.5, size.width - 1.5, size.height - 11, const Radius.circular(18));
    final x = tailLeft ? 30.0 : size.width - 30;
    final d = tailLeft ? -1.0 : 1.0;
    final path = Path()
      ..addRRect(body)
      ..moveTo(x - 9, body.bottom - 1)
      ..quadraticBezierTo(x, body.bottom + 4, x + d * 11, size.height - 1.5)
      ..quadraticBezierTo(x + d * 2, body.bottom + 3, x + 9, body.bottom - 1)
      ..close();
    canvas.drawPath(path.shift(const Offset(0, 2)), Paint()..color = const Color(0x141F6FD9));
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFD3DDF0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );
    // hide the border segment where the tail joins the body
    canvas.drawRect(Rect.fromLTRB(x - 8.5, body.bottom - 3, x + 8.5, body.bottom + 0.8), Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.tailLeft != tailLeft;
}
