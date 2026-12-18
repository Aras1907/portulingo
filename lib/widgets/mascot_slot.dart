import 'package:flutter/material.dart';
import '../characters/characters.dart';
import '../state/app_state.dart';

/// Every screen shows the mascot (Galo) only through this widget; equipped cosmetics are drawn on top.
enum MascotMood { happy, sad, cheer, sleepy, thinking }

Mood _mood(MascotMood m) => switch (m) {
      MascotMood.happy => Mood.happy,
      MascotMood.sad => Mood.sad,
      MascotMood.cheer => Mood.celebrate,
      MascotMood.sleepy => Mood.sleepy,
      MascotMood.thinking => Mood.thinking,
    };

class MascotSlot extends StatelessWidget {
  final MascotMood mood;
  final double size;
  /// slot -> cosmetic id. Null = what the player currently wears.
  final Map<String, String>? outfit;
  const MascotSlot({super.key, this.mood = MascotMood.happy, this.size = 120, this.outfit});

  Widget _stack(Map<String, String> o) => SizedBox(
        width: size,
        height: size,
        child: Stack(children: [
          CharacterView(Cast.galo, mood: _mood(mood), size: size),
          if (o.isNotEmpty) Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: OutfitPainter(o)))),
        ]),
      );

  @override
  Widget build(BuildContext context) =>
      outfit != null ? _stack(outfit!) : ListenableBuilder(listenable: app, builder: (_, _) => _stack(app.outfit));
}

/// Draws hat/scarf/glasses in unit coordinates over the rooster (tuned by eye: head centre ~ (.5,.38), neck ~ y .53).
class OutfitPainter extends CustomPainter {
  final Map<String, String> outfit;
  OutfitPainter(this.outfit);

  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width, s.height);
    Paint f(Color col) => Paint()..color = col;
    Paint st(Color col, double w) => Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round;
    switch (outfit['scarf']) {
      case 'scarf_fc':
        c.drawRRect(RRect.fromLTRBR(.30, .50, .70, .57, const Radius.circular(.035)), f(const Color(0xFFD62839)));
        for (var i = 0; i < 4; i++) {
          c.drawRect(Rect.fromLTWH(.36 + i * .09, .50, .03, .07), f(Colors.white));
        }
        c.drawRRect(RRect.fromLTRBR(.58, .55, .65, .67, const Radius.circular(.02)), f(const Color(0xFFD62839)));
      case 'scarf_azulejo':
        c.drawRRect(RRect.fromLTRBR(.30, .50, .70, .57, const Radius.circular(.035)), f(const Color(0xFF1F6FD9)));
        for (var i = 0; i < 4; i++) {
          c.drawCircle(Offset(.37 + i * .085, .535), .014, f(Colors.white));
        }
        c.drawRRect(RRect.fromLTRBR(.58, .55, .65, .67, const Radius.circular(.02)), f(const Color(0xFF1654A8)));
    }
    c.save();
    c.translate(0, .12);
    switch (outfit['glasses']) {
      case 'sunglasses':
        for (final x in [.42, .58]) {
          c.drawRRect(RRect.fromLTRBR(x - .065, .27, x + .065, .335, const Radius.circular(.025)), f(const Color(0xFF1B1B26)));
        }
        c.drawLine(const Offset(.485, .285), const Offset(.515, .285), st(const Color(0xFF1B1B26), .015));
      case 'glasses_round':
        for (final x in [.42, .58]) {
          c.drawCircle(Offset(x, .30), .05, st(const Color(0xFF3A2A1A), .013));
        }
        c.drawLine(const Offset(.47, .30), const Offset(.53, .30), st(const Color(0xFF3A2A1A), .013));
    }
    c.restore();
    c.save();
    c.translate(0, .14);
    switch (outfit['hat']) {
      case 'hat_crown':
        final p = Path()..moveTo(.38, .17)..lineTo(.37, .06)..lineTo(.44, .11)..lineTo(.5, .03)..lineTo(.56, .11)..lineTo(.63, .06)..lineTo(.62, .17)..close();
        c.drawPath(p, f(const Color(0xFFFFC53D)));
        c.drawPath(p, st(const Color(0xFFD99A0B), .01));
        c.drawCircle(const Offset(.5, .13), .014, f(const Color(0xFFE5484D)));
      case 'hat_chef':
        for (final o in [const Offset(.42, .07), const Offset(.5, .045), const Offset(.58, .07)]) {
          c.drawCircle(o, .06, f(Colors.white));
          c.drawCircle(o, .06, st(const Color(0xFFD3DDF0), .008));
        }
        c.drawRRect(RRect.fromLTRBR(.40, .09, .60, .17, const Radius.circular(.015)), f(Colors.white));
        c.drawRRect(RRect.fromLTRBR(.40, .09, .60, .17, const Radius.circular(.015)), st(const Color(0xFFD3DDF0), .008));
      case 'hat_fisherman':
        c.drawArc(const Rect.fromLTWH(.37, .05, .26, .24), 3.14159, 3.14159, true, f(const Color(0xFF1F4E8C)));
        c.drawRRect(RRect.fromLTRBR(.34, .165, .66, .195, const Radius.circular(.015)), f(const Color(0xFF16386A)));
      case 'hat_santo_antonio':
        // basil sprig tucked on top (manjerico)
        for (final o in [const Offset(.44, .10), const Offset(.5, .06), const Offset(.56, .10), const Offset(.5, .12)]) {
          c.save();
          c.translate(o.dx, o.dy);
          c.drawOval(const Rect.fromLTWH(-.035, -.02, .07, .04), f(const Color(0xFF2FB36B)));
          c.restore();
        }
        c.drawCircle(const Offset(.5, .09), .012, f(const Color(0xFFE5484D)));
    }
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(OutfitPainter o) => o.outfit != outfit;
}
