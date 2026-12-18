import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cast.dart';

const _tau = math.pi * 2;
const _ink = Color(0xFF2A2230);
const _mouthRed = Color(0xFF8E2F3C);

Paint _f(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Paints one cast member on a 100x100 logical canvas. [anim] is a looping
/// 0..1 value (one full loop = one idle cycle); pass an
/// [AlwaysStoppedAnimation] for stills.
class CharacterPainter extends CustomPainter {
  CharacterPainter(this.cast, this.mood, this.anim, {this.shadow = true})
      : super(repaint: anim);

  final Cast cast;
  final Mood mood;
  final Animation<double> anim;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    _Scene(canvas, cast, mood, anim.value).draw(shadow);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CharacterPainter old) =>
      old.cast != cast || old.mood != mood || old.anim != anim || old.shadow != shadow;
}

class _Scene {
  _Scene(this.c, this.cast, this.m, this.v);

  final Canvas c;
  final Cast cast;
  final Mood m;
  final double v;

  late final double s1 = math.sin(_tau * v);
  late final double s2 = math.sin(_tau * 2 * v);

  double get blink {
    final w = (v - 0.84) / 0.07;
    return w > 0 && w < 1 ? math.sin(math.pi * w) : 0;
  }

  /// 0..1 jump height (0 on the ground).
  double get jump => switch (m) {
        Mood.celebrate => math.sin(math.pi * 4 * v).abs(),
        Mood.happy => math.sin(math.pi * 6 * v).abs() * 0.35,
        _ => 0,
      };

  double get lift => switch (m) {
        Mood.celebrate => -jump * 11,
        Mood.happy => -jump * 11,
        Mood.sad => 3 + s1 * 0.4,
        Mood.sleepy => 2 + s1 * 1.4,
        Mood.talking => s2 * 0.6,
        _ => s1 * 1.0,
      };

  double get mouthOpen => switch (m) {
        Mood.talking => math.sin(math.pi * 8 * v).abs() * (0.75 + 0.25 * math.sin(_tau * 3 * v + 1)),
        Mood.celebrate => 0.85 + 0.15 * math.sin(math.pi * 8 * v),
        Mood.happy => 0.45,
        Mood.sleepy => 0.2 + 0.15 * s1,
        _ => 0,
      };

  double get headTilt => switch (m) {
        Mood.thinking => 0.1,
        Mood.sad => 0.0,
        Mood.sleepy => 0.1 + 0.03 * s1,
        Mood.celebrate => 0.05 * s2,
        Mood.talking => 0.03 * s2,
        _ => 0,
      };

  double get headDy => switch (m) {
        Mood.sad => 2.5,
        Mood.sleepy => 2.0,
        _ => 0,
      };

  void draw(bool shadow) {
    c.save();
    c.translate(50, 94);
    c.scale(0.86);
    c.translate(-50, -94);

    if (shadow) {
      final k = 1 - jump * 0.35;
      c.drawOval(Rect.fromCenter(center: const Offset(50, 94), width: 58 * k, height: 7 * k), _f(const Color(0x22000000)));
    }
    c.save();
    c.translate(0, lift);
    final sq = 1 - 0.05 * (1 - jump) * (m == Mood.celebrate ? 1 : 0.3) + (m == Mood.sad ? -0.02 : 0);
    c.translate(50, 93);
    c.scale(1 / sq, sq);
    c.translate(-50, -93);
    switch (cast) {
      case Cast.galo:
        _galo();
      case Cast.lurdes:
        _lurdes();
      case Cast.tiago:
        _tiago();
      case Cast.ines:
        _ines();
      case Cast.manuel:
        _manuel();
      case Cast.rita:
        _rita();
      case Cast.bolacha:
        _bolacha();
    }
    c.restore();
    _effects();
    c.restore();
  }

  // ---------------------------------------------------------------- helpers

  void _rot(Offset pivot, double ang, VoidCallback f) {
    c.save();
    c.translate(pivot.dx, pivot.dy);
    c.rotate(ang);
    c.translate(-pivot.dx, -pivot.dy);
    f();
    c.restore();
  }

  void _headGroup(VoidCallback f, {Offset pivot = const Offset(50, 58)}) {
    c.save();
    c.translate(0, headDy);
    _rot(pivot, headTilt, f);
    c.restore();
  }

  Path _heart(Offset p, double s) => Path()
    ..moveTo(p.dx, p.dy + s * 0.9)
    ..cubicTo(p.dx - s * 1.6, p.dy + s * 0.0, p.dx - s * 0.9, p.dy - s * 1.1, p.dx, p.dy - s * 0.35)
    ..cubicTo(p.dx + s * 0.9, p.dy - s * 1.1, p.dx + s * 1.6, p.dy + s * 0.0, p.dx, p.dy + s * 0.9);

  void _flower(Offset p, double r, Color petal, Color center) {
    for (var i = 0; i < 5; i++) {
      final a = _tau * i / 5 - math.pi / 2;
      c.drawCircle(p + Offset(math.cos(a), math.sin(a)) * (r * 0.62), r * 0.46, _f(petal));
    }
    c.drawCircle(p, r * 0.38, _f(center));
  }

  void _sparkle(Offset p, double r, Color col) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = _tau * i / 8 - math.pi / 2;
      final rr = i.isEven ? r : r * 0.28;
      final pt = p + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(path..close(), _f(col));
  }

  void _arm(Offset a, Offset b, Color sleeve, Color hand, {double w = 9.5, double hr = 4.4}) {
    c.drawLine(a, b, _s(sleeve, w));
    c.drawCircle(b, hr, _f(hand));
  }

  (Offset, Offset) _hands() {
    switch (m) {
      case Mood.celebrate:
        final w = math.sin(math.pi * 8 * v) * 3;
        return (Offset(23, 36 + w), Offset(77, 36 - w));
      case Mood.happy:
        return (const Offset(26, 76), const Offset(74, 76));
      case Mood.sad:
        return (const Offset(35, 86), const Offset(65, 86));
      case Mood.thinking:
        return (const Offset(33, 84), const Offset(59, 61));
      case Mood.talking:
        return (const Offset(29, 83), Offset(76, 64 + math.sin(_tau * 3 * v) * 4));
      case Mood.sleepy:
        return (const Offset(35, 86), const Offset(65, 86));
      case Mood.idle:
        return (Offset(29 + s1 * 0.5, 83), Offset(71 - s1 * 0.5, 83));
    }
  }

  void _humanArms(Color sleeve, Color skin) {
    final (l, r) = _hands();
    _arm(const Offset(33, 64), l, sleeve, skin);
    _arm(const Offset(67, 64), r, sleeve, skin);
  }

  void _torso(Color col, {double l = 27, double r = 73, double top = 55}) {
    c.drawRRect(
      RRect.fromLTRBAndCorners(l, top, r, 94, topLeft: const Radius.circular(20), topRight: const Radius.circular(20), bottomLeft: const Radius.circular(6), bottomRight: const Radius.circular(6)),
      _f(col),
    );
  }

  void _humanHead(Color skin, {double cx = 50, double cy = 40, double rx = 21.5, double ry = 20}) {
    c.drawCircle(Offset(cx - rx + 0.5, cy + 2), 4.2, _f(skin));
    c.drawCircle(Offset(cx + rx - 0.5, cy + 2), 4.2, _f(skin));
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2), _f(skin));
  }

  void _neck(Color skin) =>
      c.drawRRect(RRect.fromLTRBR(43, 53, 57, 64, const Radius.circular(4)), _f(skin));

  // ------------------------------------------------------------------ face

  void _eyes(double cx, double ey, double dx, double er,
      {Color ink = _ink, Color brow = const Color(0xFF4A3428), bool white = false, bool lashes = false, double browW = 1.7}) {
    final b = blink;
    for (final side in [-1.0, 1.0]) {
      final x = cx + side * dx;
      switch (m) {
        case Mood.happy || Mood.celebrate:
          c.drawArc(Rect.fromCenter(center: Offset(x, ey + er * 0.55), width: er * 2.4, height: er * 2.2), math.pi * 1.08, math.pi * 0.84, false, _s(ink, er * 0.55));
        case Mood.sleepy:
          c.drawArc(Rect.fromCenter(center: Offset(x, ey - er * 0.5), width: er * 2.4, height: er * 1.6), math.pi * 0.1, math.pi * 0.8, false, _s(ink, er * 0.55));
        default:
          final ry = er * 1.25 * (1 - b * 0.92);
          var px = 0.0, py = 0.0;
          if (m == Mood.thinking) {
            px = er * 0.35;
            py = -er * 0.4;
          } else if (m == Mood.sad) {
            py = er * 0.2;
          }
          if (white) {
            c.drawOval(Rect.fromCenter(center: Offset(x, ey), width: er * 2.7, height: ry * 2.35), _f(Colors.white));
            c.drawOval(Rect.fromCenter(center: Offset(x + px, ey + py), width: er * 1.5, height: math.max(ry * 1.5, 0.6)), _f(_ink));
            if (b < 0.5) c.drawCircle(Offset(x + px - er * 0.25, ey + py - er * 0.35), er * 0.3, _f(Colors.white));
          } else {
            c.drawOval(Rect.fromCenter(center: Offset(x, ey), width: er * 2, height: math.max(ry * 2, 0.8)), _f(ink));
            if (b < 0.5) {
              c.drawCircle(Offset(x + px - er * 0.3, ey + py - er * 0.4), er * 0.38, _f(Colors.white));
              c.drawCircle(Offset(x + px + er * 0.3, ey + py + er * 0.35), er * 0.17, _f(Colors.white));
            }
            if (lashes) {
              c.drawLine(Offset(x + side * er * 0.9, ey - er * 0.7), Offset(x + side * er * 1.7, ey - er * 1.3), _s(ink, 1.1));
            }
          }
      }
      // brow
      final yb = ey - er * (white ? 2.2 : 2.1);
      final inner = Offset(x - side * er * 1.1, yb);
      final outer = Offset(x + side * er * 1.2, yb);
      var ia = 0.0, oa = 0.0, ca = -er * 0.5;
      switch (m) {
        case Mood.happy || Mood.celebrate:
          ia = oa = -er * 0.5;
          ca = -er * 1.0;
        case Mood.sad:
          ia = -er * 0.9;
          oa = er * 0.4;
          ca = -er * 0.3;
        case Mood.thinking:
          final up = side < 0 ? -er * 0.9 : er * 0.15;
          ia = oa = up;
        case Mood.talking:
          ia = oa = -er * 0.3 * mouthOpen;
        case Mood.sleepy:
          ia = oa = er * 0.4;
          ca = -er * 0.2;
        default:
      }
      final bp = Path()
        ..moveTo(inner.dx, inner.dy + ia)
        ..quadraticBezierTo((inner.dx + outer.dx) / 2, yb + ca + (ia + oa) / 2, outer.dx, outer.dy + oa);
      c.drawPath(bp, _s(brow, browW));
    }
  }

  void _cheeks(double cx, double y, double dx, double r, [Color col = const Color(0xFFFF7A8A)]) {
    for (final s in [-1.0, 1.0]) {
      c.drawOval(Rect.fromCenter(center: Offset(cx + s * dx, y), width: r * 2.2, height: r * 1.5), _f(col.withValues(alpha: 0.45)));
    }
  }

  void _mouth(double cx, double my, double w, {Color col = _mouthRed}) {
    final o = mouthOpen;
    void open(double wide, double depth) {
      final p = Path()
        ..moveTo(cx - wide, my)
        ..quadraticBezierTo(cx, my + depth * 1.9, cx + wide, my)
        ..quadraticBezierTo(cx, my - depth * 0.15, cx - wide, my);
      c.drawPath(p, _f(col));
      c.save();
      c.clipPath(p);
      c.drawCircle(Offset(cx, my + depth * 1.05), wide * 0.55, _f(const Color(0xFFFF7A8A)));
      c.restore();
    }

    switch (m) {
      case Mood.celebrate:
        open(w * 0.7, w * 0.8 * o);
      case Mood.happy:
        open(w * 0.6, w * 0.5);
      case Mood.talking:
        final p = Rect.fromCenter(center: Offset(cx, my + w * 0.15 * o), width: w * 0.8, height: math.max(w * 0.14, w * 0.75 * o));
        c.drawOval(p, _f(col));
        c.save();
        c.clipPath(Path()..addOval(p));
        c.drawCircle(Offset(cx, p.bottom), w * 0.3, _f(const Color(0xFFFF7A8A)));
        c.restore();
      case Mood.sad:
        c.drawPath(Path()..moveTo(cx - w * 0.4, my + 1.5)..quadraticBezierTo(cx, my - w * 0.4, cx + w * 0.4, my + 1.5), _s(col, 1.7));
      case Mood.thinking:
        c.drawPath(Path()..moveTo(cx - w * 0.2, my + 0.5)..quadraticBezierTo(cx + w * 0.2, my - 1.2, cx + w * 0.6, my - 0.8), _s(col, 1.7));
      case Mood.sleepy:
        c.drawOval(Rect.fromCenter(center: Offset(cx, my + 1), width: w * 0.4, height: w * (0.2 + 0.3 * o)), _f(col));
      case Mood.idle:
        c.drawPath(Path()..moveTo(cx - w * 0.45, my)..quadraticBezierTo(cx, my + w * 0.55, cx + w * 0.45, my), _s(col, 1.7));
    }
  }

  void _tears(double cx, double ey, double dx, double er) {
    if (m != Mood.sad) return;
    final t = (v * 3) % 1;
    for (final side in [-1.0, 1.0]) {
      final x = cx + side * dx;
      c.drawLine(Offset(x, ey + er), Offset(x, ey + er * 2.4), _s(const Color(0xFF8ED3FF), er * 0.55));
      final y = ey + er * 1.6 + t * 9;
      final a = (1 - t * 0.8);
      final drop = Path()
        ..moveTo(x, y - er * 0.9)
        ..quadraticBezierTo(x + er * 0.85, y + er * 0.2, x, y + er * 0.8)
        ..quadraticBezierTo(x - er * 0.85, y + er * 0.2, x, y - er * 0.9);
      c.drawPath(drop, _f(const Color(0xFF6FC3FF).withValues(alpha: a)));
    }
  }

  void _face(double cx, double ey, double dx, double er, double my, double mw,
      {Color brow = const Color(0xFF4A3428), Color mouth = _mouthRed, bool lashes = false, double cheekY = 0}) {
    _cheeks(cx, cheekY == 0 ? ey + er * 2.3 : cheekY, dx * 1.5, er * 0.95);
    _mouth(cx, my, mw, col: mouth);
    _eyes(cx, ey, dx, er, brow: brow, lashes: lashes);
    _tears(cx, ey, dx, er);
  }

  // ---------------------------------------------------------------- effects

  void _effects() {
    switch (m) {
      case Mood.celebrate:
        const cols = [Color(0xFFFFC93C), Color(0xFFE5484D), Color(0xFF3DBE5A), Color(0xFF1F6FD9), Color(0xFFFF8FB1)];
        for (var i = 0; i < 16; i++) {
          final p = (v * 2 + i * 0.137) % 1;
          final x = 6 + ((i * 37) % 88) + math.sin(p * 9 + i) * 3;
          final y = -4 + p * 104;
          c.save();
          c.translate(x, y);
          c.rotate(p * 12 + i);
          c.drawRRect(RRect.fromRectXY(Rect.fromCenter(center: Offset.zero, width: 3.4, height: 1.9), 0.6, 0.6), _f(cols[i % cols.length]));
          c.restore();
        }
        for (var i = 0; i < 3; i++) {
          final k = (math.sin(_tau * (v * 2 + i / 3)) + 1) / 2;
          final pos = [const Offset(14, 30), const Offset(88, 22), const Offset(80, 60)][i];
          _sparkle(pos, 3 + 3.5 * k, const Color(0xFFFFC93C));
        }
      case Mood.happy:
        for (var i = 0; i < 2; i++) {
          final k = (math.sin(_tau * (v * 3 + i / 2)) + 1) / 2;
          _sparkle([const Offset(16, 28), const Offset(86, 34)][i], 2 + 3 * k, const Color(0xFFFFC93C));
        }
      case Mood.sleepy:
        for (var k = 0; k < 3; k++) {
          final p = (v + k / 3) % 1;
          final o = Offset(68 + p * 12, 30 - p * 20);
          final r = 2.2 + p * 3.2;
          final a = math.sin(math.pi * p);
          final z = Path()
            ..moveTo(o.dx - r, o.dy - r)
            ..lineTo(o.dx + r, o.dy - r)
            ..lineTo(o.dx - r, o.dy + r)
            ..lineTo(o.dx + r, o.dy + r);
          c.drawPath(z, _s(const Color(0xFF4F8DE8).withValues(alpha: a), 1.6));
        }
      case Mood.thinking:
        final n = ((v * 3) % 1 * 4).floor();
        final dots = [(const Offset(70, 30), 1.5), (const Offset(76, 22), 2.3), (const Offset(85, 12), 3.6)];
        for (var i = 0; i < 3; i++) {
          c.drawCircle(dots[i].$1, dots[i].$2, _f(const Color(0xFF9AA7C0).withValues(alpha: i < n ? 1 : 0.35)));
        }
      default:
    }
  }

  // ----------------------------------------------------------------- GALO

  void _wing(double ang) {
    _rot(const Offset(24, 60), ang, () {
      final p = Path()
        ..moveTo(26, 58)
        ..cubicTo(10, 58, 8, 78, 16, 88)
        ..cubicTo(21, 92, 29, 82, 30, 68)
        ..close();
      c.drawPath(p, _f(const Color(0xFF3A3A48)));
      final cols = [const Color(0xFFE5484D), const Color(0xFFFFC93C), const Color(0xFF3DBE5A)];
      for (var i = 0; i < 3; i++) {
        c.drawArc(Rect.fromCenter(center: Offset(21.5 + i * 0.5, 78), width: 14 - i * 3.5, height: 22 - i * 5), 0.55, 1.5, false, _s(cols[i], 2.2));
      }
    });
  }

  void _galo() {
    final flap = m == Mood.celebrate ? 0.25 + 0.95 * math.sin(math.pi * 8 * v).abs() : 0.0;
    final wingAng = switch (m) {
      Mood.celebrate => flap,
      Mood.happy => 0.15 + 0.2 * math.sin(math.pi * 6 * v).abs(),
      Mood.sad => -0.12,
      Mood.sleepy => -0.05,
      Mood.talking => 0.1 + 0.15 * math.sin(math.pi * 8 * v).abs(),
      Mood.thinking => 0.05,
      Mood.idle => 0.05 + 0.04 * s1,
    };
    // tail feathers fanned behind
    final fcols = [const Color(0xFF1F6FD9), const Color(0xFF3DBE5A), const Color(0xFFFFC93C), const Color(0xFFE5484D)];
    final fang = [-66.0, -40.0, 40.0, 66.0];
    final fcol = [fcols[3], fcols[2], fcols[1], fcols[0]];
    for (var i = 0; i < 4; i++) {
      final a = fang[i] * math.pi / 180 + s1 * 0.03 * (i.isEven ? 1 : -1) + (m == Mood.sad ? fang[i].sign * -0.1 : 0);
      _rot(const Offset(50, 64), a, () {
        final f = Path()
          ..moveTo(50, 64)
          ..cubicTo(40, 50, 40, 26, 50, 14)
          ..cubicTo(60, 26, 60, 50, 50, 64);
        c.drawPath(f, _f(fcol[i]));
        c.drawPath(Path()..moveTo(50, 56)..lineTo(50, 24), _s(Colors.white.withValues(alpha: 0.35), 1.6));
      });
    }
    // feet
    for (final x in [41.0, 59.0]) {
      c.drawLine(Offset(x, 90), Offset(x, 93.5), _s(const Color(0xFFFF9F1C), 3));
      for (final d in [-4.0, 0.0, 4.0]) {
        c.drawLine(Offset(x, 93.2), Offset(x + d, 95.2), _s(const Color(0xFFFF9F1C), 2.4));
      }
    }
    // wings (behind body edge)
    _wing(wingAng);
    c.save();
    c.translate(100, 0);
    c.scale(-1, 1);
    _wing(wingAng);
    c.restore();
    // body
    c.drawOval(const Rect.fromLTRB(19, 40, 81, 93), _f(const Color(0xFF22222B)));
    // belly pattern
    c.save();
    c.clipPath(Path()..addOval(const Rect.fromLTRB(19, 40, 81, 93)));
    // scalloped coloured feather row
    final rowCols = [const Color(0xFFE5484D), const Color(0xFFFFC93C), const Color(0xFF3DBE5A), const Color(0xFF1F6FD9)];
    for (var i = 0; i < 9; i++) {
      c.drawArc(Rect.fromCenter(center: Offset(26 + i * 6, 88.5), width: 8, height: 8), math.pi, math.pi, false, _s(rowCols[i % 4], 1.8));
    }
    c.restore();
    // heart
    c.drawPath(_heart(const Offset(50, 67), 9.5), _f(const Color(0xFFE5484D)));
    c.drawPath(_heart(const Offset(50, 67), 9.5), _s(const Color(0xFFFFC93C), 1.4));
    c.drawCircle(const Offset(50, 66), 1.9, _f(Colors.white));
    // flowers + leaves
    for (final s in [-1.0, 1.0]) {
      final x = 50 + s * 22;
      c.drawLine(Offset(x, 82), Offset(x - s * 4, 74), _s(const Color(0xFF3DBE5A), 1.6));
      c.drawOval(Rect.fromCenter(center: Offset(x - s * 4.5, 80), width: 7, height: 3.2), _f(const Color(0xFF3DBE5A)));
      _flower(Offset(x, 69), 7.5, s < 0 ? const Color(0xFFFFC93C) : Colors.white, s < 0 ? const Color(0xFFE5484D) : const Color(0xFF1F6FD9));
    }
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(41 + i * 6, 79 + (i == 1 || i == 2 ? 2 : 0)), 1.1, _f(i.isEven ? const Color(0xFFFFC93C) : Colors.white));
    }
    _headGroup(() {
      // comb
      const red = Color(0xFFE5484D);
      c.drawOval(Rect.fromCenter(center: const Offset(50, 21), width: 19, height: 6), _f(red));
      c.drawCircle(const Offset(42.5, 18.5), 5, _f(red));
      c.drawCircle(const Offset(50, 14.5), 6, _f(red));
      c.drawCircle(const Offset(57.5, 18.5), 5, _f(red));
      // head
      c.drawCircle(const Offset(50, 36), 18.5, _f(const Color(0xFF22222B)));
      _cheeks(50, 44, 14.5, 3.6, const Color(0xFFFF6B7A));
      // wattle
      final o = mouthOpen;
      c.drawOval(Rect.fromCenter(center: Offset(50, 51 + o * 3), width: 6.5, height: 8), _f(red));
      // beak
      final lowerY = 43.5 + o * 2.5;
      if (o > 0.05) c.drawOval(Rect.fromCenter(center: Offset(50, 43 + o * 1.5), width: 10, height: 3 + o * 5), _f(_mouthRed));
      c.drawPath(
        Path()
          ..moveTo(44.5, lowerY)
          ..quadraticBezierTo(50, lowerY + 1.5, 55.5, lowerY)
          ..quadraticBezierTo(54, lowerY + 4 + o * 3.5, 50, lowerY + 5.5 + o * 3.5)
          ..quadraticBezierTo(46, lowerY + 4 + o * 3.5, 44.5, lowerY),
        _f(const Color(0xFFFF9F1C)),
      );
      final uy = 40.5 - o * 1.2;
      c.drawPath(
        Path()
          ..moveTo(43, uy)
          ..quadraticBezierTo(50, uy - 3.5, 57, uy)
          ..quadraticBezierTo(55, uy + 5.5, 50, uy + 7)
          ..quadraticBezierTo(45, uy + 5.5, 43, uy),
        _f(const Color(0xFFFFC93C)),
      );
      _eyes(50, 34.5, 9.2, 4.4, ink: Colors.white, brow: const Color(0xFFF2F2F8), white: true, browW: 1.9);
      _tears(50, 34.5, 9.2, 4.4);
    }, pivot: const Offset(50, 56));
  }

  // --------------------------------------------------------------- LURDES

  void _lurdes() {
    const skin = Color(0xFFF2C6A0), hair = Color(0xFFCDD1DB), card = Color(0xFFC2566B);
    _torso(card);
    // blouse V + pearls + buttons
    c.drawPath(Path()..moveTo(41, 55)..lineTo(59, 55)..lineTo(50, 74)..close(), _f(const Color(0xFFFFF4E6)));
    c.drawLine(const Offset(50, 74), const Offset(50, 93), _s(const Color(0xFFA8445A), 1.2));
    for (var i = 0; i < 3; i++) {
      c.drawCircle(Offset(50, 79 + i * 6.0), 1.5, _f(const Color(0xFFFFC93C)));
    }
    c.drawRRect(RRect.fromLTRBR(56, 78, 69, 90, const Radius.circular(3)), _s(const Color(0xFFA8445A), 1.2));
    c.drawRRect(RRect.fromLTRBR(31, 78, 44, 90, const Radius.circular(3)), _s(const Color(0xFFA8445A), 1.2));
    for (var i = 0; i < 7; i++) {
      final a = math.pi * (0.15 + i * 0.7 / 6);
      c.drawCircle(Offset(50 - math.cos(a) * 8.5, 56 + math.sin(a) * 6.5), 1.3, _f(Colors.white));
    }
    _headGroup(() {
      _neck(skin);
      // bun
      c.drawCircle(const Offset(50, 14.5), 9.5, _f(hair));
      c.drawArc(const Rect.fromLTWH(44, 9, 11, 11), 0.3, 4.2, false, _s(const Color(0xFFAEB3C2), 1.3));
      c.drawOval(Rect.fromCenter(center: const Offset(50, 33), width: 49, height: 41), _f(hair));
      _humanHead(skin, cy: 41, rx: 20.5, ry: 19);
      c.drawPath(
        Path()
          ..moveTo(28.5, 40)
          ..cubicTo(26, 22, 42, 17, 50, 17.5)
          ..cubicTo(58, 17, 74, 22, 71.5, 40)
          ..quadraticBezierTo(50, 22, 28.5, 40),
        _f(hair),
      );
      _face(50, 42, 8.6, 3.0, 52, 8, brow: const Color(0xFF8D909C));
      // glasses
      const gl = Color(0xFF8C3B6E);
      for (final s in [-1.0, 1.0]) {
        c.drawCircle(Offset(50 + s * 8.6, 42), 6.4, _s(gl, 1.5));
      }
      c.drawArc(Rect.fromCenter(center: const Offset(50, 41), width: 4.5, height: 4), math.pi * 1.1, math.pi * 0.8, false, _s(gl, 1.3));
      c.drawCircle(const Offset(29.5, 47), 1.6, _f(const Color(0xFFFFC93C)));
      c.drawCircle(const Offset(70.5, 47), 1.6, _f(const Color(0xFFFFC93C)));
    });
    _humanArms(card, skin);
  }

  // ---------------------------------------------------------------- TIAGO

  void _tiago() {
    const skin = Color(0xFFE3AB7C), hair = Color(0xFF3B2A20), hood = Color(0xFF3DBE5A), dark = Color(0xFF2FA04A);
    c.drawOval(Rect.fromCenter(center: const Offset(50, 59), width: 46, height: 16), _f(dark));
    _torso(hood);
    c.drawRRect(RRect.fromLTRBR(37, 79, 63, 93, const Radius.circular(5)), _f(dark));
    for (final x in [44.0, 56.0]) {
      c.drawLine(Offset(x, 61), Offset(x + (x < 50 ? 0.5 : -0.5), 73), _s(Colors.white, 1.5));
      c.drawCircle(Offset(x, 73.5), 1.5, _f(Colors.white));
    }
    c.drawCircle(const Offset(50, 86), 2.4, _f(const Color(0xFFFFC93C)));
    _headGroup(() {
      _neck(skin);
      _humanHead(skin);
      // curly hair
      c.drawOval(Rect.fromCenter(center: const Offset(50, 29), width: 40, height: 12), _f(hair));
      for (var i = 0; i < 13; i++) {
        final a = math.pi * (1.0 + i / 12);
        c.drawCircle(Offset(50 + math.cos(a) * 17.5, 32 + math.sin(a) * 16.5), 6, _f(hair));
      }
      for (var i = 0; i < 4; i++) {
        c.drawCircle(Offset(38 + i * 8.0, 28.5 + (i == 1 || i == 2 ? 1.5 : 0)), 5, _f(hair));
      }
      _face(50, 43, 8.4, 3.1, 52, 8.5, brow: hair);
      // headphones
      c.drawArc(Rect.fromCenter(center: const Offset(50, 40), width: 51, height: 50), math.pi, math.pi, false, _s(const Color(0xFF2B2F3A), 3.2));
      for (final x in [27.0, 73.0]) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 41), width: 8, height: 15), const Radius.circular(4)), _f(const Color(0xFFE5484D)));
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 41), width: 3.5, height: 9), const Radius.circular(2)), _f(const Color(0xFFB8303A)));
      }
    });
    _humanArms(hood, skin);
  }

  // ----------------------------------------------------------------- INES

  void _ines() {
    const skin = Color(0xFFF5CDAB), hair = Color(0xFF9A4A2B), top = Color(0xFFF28AA0), apron = Color(0xFFFBFCFF);
    final sway = math.sin(_tau * 2 * v) * 0.18 + (m == Mood.celebrate ? math.sin(math.pi * 8 * v) * 0.2 : 0);
    _torso(top);
    // apron
    c.drawLine(const Offset(39, 63), const Offset(35, 55), _s(apron, 3));
    c.drawLine(const Offset(61, 63), const Offset(65, 55), _s(apron, 3));
    final bib = RRect.fromLTRBAndCorners(35, 62, 65, 94, topLeft: const Radius.circular(8), topRight: const Radius.circular(8));
    c.drawRRect(bib, _f(apron));
    c.drawRRect(bib, _s(const Color(0xFF1F6FD9), 1.4));
    // pastel de nata badge
    c.drawCircle(const Offset(50, 72), 5.2, _f(const Color(0xFFE7A94E)));
    c.drawCircle(const Offset(50, 72), 3.6, _f(const Color(0xFFFFE08A)));
    c.drawCircle(const Offset(49, 71), 0.9, _f(const Color(0xFFB5651D)));
    c.drawCircle(const Offset(51.5, 73), 0.9, _f(const Color(0xFFB5651D)));
    c.drawRRect(RRect.fromLTRBR(40, 80, 60, 90, const Radius.circular(3)), _s(const Color(0xFF1F6FD9), 1.2));
    _headGroup(() {
      // ponytail
      _rot(const Offset(67, 27), sway, () {
        c.drawPath(
          Path()
            ..moveTo(67, 22)
            ..cubicTo(84, 18, 92, 40, 82, 58)
            ..cubicTo(78, 46, 72, 38, 66, 33)
            ..close(),
          _f(hair),
        );
        c.drawCircle(const Offset(67, 27), 3.6, _f(const Color(0xFFFFC93C)));
      });
      _neck(skin);
      _humanHead(skin);
      c.drawPath(
        Path()
          ..moveTo(28.5, 41)
          ..cubicTo(25, 20, 42, 16, 50, 17)
          ..cubicTo(60, 16, 75, 22, 71.5, 41)
          ..quadraticBezierTo(42, 20, 28.5, 41),
        _f(hair),
      );
      _face(50, 42, 8.4, 3.1, 51.5, 8, brow: hair, lashes: true);
      c.drawCircle(const Offset(28.5, 46), 1.5, _f(const Color(0xFFFFC93C)));
    });
    _humanArms(top, skin);
  }

  // --------------------------------------------------------------- MANUEL

  void _manuel() {
    const skin = Color(0xFFE6B08A), navy = Color(0xFF254A96), grey = Color(0xFFDADCE2);
    _torso(navy);
    c.drawPath(Path()..moveTo(41, 55)..lineTo(59, 55)..lineTo(50, 70)..close(), _f(Colors.white));
    c.drawPath(Path()..moveTo(44, 56)..lineTo(56, 56)..lineTo(50, 67)..close(), _f(const Color(0xFFE5484D)));
    c.drawPath(Path()..moveTo(41, 55)..lineTo(50, 74)..lineTo(36, 62)..close(), _f(const Color(0xFF3563B8)));
    c.drawPath(Path()..moveTo(59, 55)..lineTo(50, 74)..lineTo(64, 62)..close(), _f(const Color(0xFF3563B8)));
    for (final x in [43.0, 57.0]) {
      for (var i = 0; i < 3; i++) {
        c.drawCircle(Offset(x, 74 + i * 7.0), 1.8, _f(const Color(0xFFFFC93C)));
      }
    }
    _headGroup(() {
      _neck(skin);
      c.drawOval(Rect.fromCenter(center: const Offset(29.5, 43), width: 7, height: 12), _f(grey));
      c.drawOval(Rect.fromCenter(center: const Offset(70.5, 43), width: 7, height: 12), _f(grey));
      _humanHead(skin, cy: 41.5, rx: 21.5, ry: 20);
      c.drawCircle(const Offset(50, 47), 4, _f(const Color(0xFFD98F6C)));
      _face(50, 43.5, 8.6, 2.7, 56.5, 8, brow: grey, cheekY: 50);
      // moustache
      for (final s in [-1.0, 1.0]) {
        c.save();
        c.translate(50 + s * 7.5, 51.5);
        c.rotate(-s * 0.22);
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: 15, height: 6.5), _f(grey));
        c.restore();
        c.drawCircle(Offset(50 + s * 14.5, 51), 2.1, _f(grey));
      }
      // cap
      c.save();
      c.translate(0, -3);
      c.drawPath(Path()..moveTo(26.5, 31)..cubicTo(25, 6, 75, 6, 73.5, 31)..close(), _f(navy));
      c.drawRRect(RRect.fromLTRBR(26, 26.5, 74, 33, const Radius.circular(3)), _f(const Color(0xFF1B3772)));
      c.drawPath(Path()..moveTo(34, 32)..quadraticBezierTo(50, 40, 66, 32)..close(), _f(const Color(0xFF16305F)));
      c.drawCircle(const Offset(50, 20), 4.8, _f(const Color(0xFFFFC93C)));
      c.drawCircle(const Offset(50, 20), 2.3, _f(const Color(0xFFE5484D)));
      c.restore();
    });
    _humanArms(navy, skin);
  }

  // ----------------------------------------------------------------- RITA

  void _rita() {
    const skin = Color(0xFFF0C09A), hair = Color(0xFF1E1B26), shawl = Color(0xFF2A2633), dress = Color(0xFF8E2F4F);
    _torso(dress);
    c.drawPath(
      Path()
        ..moveTo(38, 55)
        ..lineTo(50, 76)
        ..lineTo(62, 55)
        ..cubicTo(73, 57, 81, 70, 81, 92)
        ..lineTo(19, 92)
        ..cubicTo(19, 70, 27, 57, 38, 55)
        ..close(),
      _f(shawl),
    );
    for (var i = 0; i < 14; i++) {
      final x = 21.5 + i * 4.2;
      c.drawLine(Offset(x, 91), Offset(x, 94.5), _s(shawl, 1.4));
    }
    c.drawCircle(const Offset(50, 76), 3, _f(const Color(0xFFFFC93C)));
    c.drawCircle(const Offset(50, 76), 1.4, _f(const Color(0xFFE5484D)));
    _headGroup(() {
      // long back hair
      c.drawOval(Rect.fromCenter(center: const Offset(50, 40), width: 56, height: 52), _f(hair));
      c.drawRRect(RRect.fromLTRBAndCorners(22, 40, 78, 68, bottomLeft: const Radius.circular(10), bottomRight: const Radius.circular(10)), _f(hair));
      _neck(skin);
      _humanHead(skin, rx: 20.5);
      c.drawPath(
        Path()
          ..moveTo(28.5, 44)
          ..cubicTo(25, 22, 44, 16, 50, 19)
          ..cubicTo(56, 16, 75, 22, 71.5, 44)
          ..cubicTo(66, 36, 58, 29, 50, 26)
          ..cubicTo(42, 29, 34, 36, 28.5, 44)
          ..close(),
        _f(hair),
      );
      _face(50, 43, 8.3, 3.0, 52, 7.5, brow: hair, mouth: const Color(0xFFC93A4B), lashes: true);
      // rose
      for (final s in [-1.0, 1.0]) {
        c.drawOval(Rect.fromCenter(center: Offset(65 + s * 5, 25 + s * 2), width: 8, height: 3.4), _f(const Color(0xFF3DBE5A)));
      }
      c.drawCircle(const Offset(65, 25), 5.4, _f(const Color(0xFFE5484D)));
      c.drawArc(Rect.fromCenter(center: const Offset(65, 25), width: 6, height: 6), 0.5, 4, false, _s(const Color(0xFFB8303A), 1.2));
      for (final x in [28.5, 71.5]) {
        c.drawCircle(Offset(x, 49), 1.6, _f(const Color(0xFFFFC93C)));
      }
    });
    _humanArms(dress, skin);
  }

  // -------------------------------------------------------------- BOLACHA

  void _bolacha() {
    const orange = Color(0xFFF59A2B), dark = Color(0xFFD9741A), cream = Color(0xFFFFE6BE);
    // tail
    _rot(const Offset(68, 86), s1 * 0.18 + (m == Mood.celebrate ? s2 * 0.2 : 0), () {
      c.drawPath(Path()..moveTo(68, 86)..cubicTo(88, 90, 94, 66, 82, 56), _s(orange, 7.5));
      c.drawCircle(const Offset(82, 56), 3.8, _f(cream));
      c.drawLine(const Offset(90, 79), const Offset(93, 77), _s(dark, 2));
    });
    // body
    c.drawOval(Rect.fromCenter(center: const Offset(50, 78), width: 48, height: 36), _f(orange));
    c.drawOval(Rect.fromCenter(center: const Offset(50, 83), width: 26, height: 22), _f(cream));
    for (final s in [-1.0, 1.0]) {
      for (var i = 0; i < 2; i++) {
        c.drawLine(Offset(50 + s * 23.5, 72 + i * 6), Offset(50 + s * 18, 73.5 + i * 6), _s(dark, 2));
      }
    }
    // paws
    final (l, r) = switch (m) {
      Mood.celebrate => (Offset(33, 60 + math.sin(math.pi * 8 * v) * 3), Offset(67, 60 - math.sin(math.pi * 8 * v) * 3)),
      Mood.thinking => (const Offset(41, 91), const Offset(56, 62)),
      Mood.talking => (const Offset(41, 91), Offset(70, 74 + math.sin(_tau * 3 * v) * 3)),
      Mood.happy => (const Offset(39, 88), const Offset(61, 88)),
      _ => (const Offset(41, 91), const Offset(59, 91)),
    };
    _arm(const Offset(40, 80), l, orange, cream, w: 8, hr: 5);
    _arm(const Offset(60, 80), r, orange, cream, w: 8, hr: 5);
    _headGroup(() {
      // ears
      for (final s in [-1.0, 1.0]) {
        c.drawPath(Path()..moveTo(50 + s * 25, 40)..lineTo(50 + s * 22, 14)..lineTo(50 + s * 8.5, 27)..close(), _f(orange));
        c.drawPath(Path()..moveTo(50 + s * 22, 33)..lineTo(50 + s * 20.5, 20)..lineTo(50 + s * 13.5, 28)..close(), _f(const Color(0xFFFF9FB0)));
      }
      c.drawOval(Rect.fromCenter(center: const Offset(50, 46), width: 58, height: 46), _f(orange));
      // forehead stripes
      for (final dx in [-6.0, 0.0, 6.0]) {
        c.drawLine(Offset(50 + dx, 25.5), Offset(50 + dx * 0.8, dx == 0 ? 33 : 31), _s(dark, 2.2));
      }
      // muzzle
      c.drawOval(Rect.fromCenter(center: const Offset(50, 54.5), width: 24, height: 15), _f(cream));
      _cheeks(50, 52, 19, 3.4);
      _eyes(50, 44, 12, 3.7, ink: const Color(0xFF2A2230), brow: dark);
      _tears(50, 44, 12, 3.7);
      // nose + mouth
      c.drawPath(Path()..moveTo(47.2, 49.5)..lineTo(52.8, 49.5)..lineTo(50, 53)..close(), _f(const Color(0xFFFF7A8A)));
      final o = mouthOpen;
      final dirn = m == Mood.sad ? -1.0 : 1.0;
      if (o > 0.1) {
        c.drawOval(Rect.fromCenter(center: Offset(50, 56 + o * 1.5), width: 6, height: 2 + o * 6), _f(_mouthRed));
      }
      for (final s in [-1.0, 1.0]) {
        c.drawPath(Path()..moveTo(50, 53)..quadraticBezierTo(50 + s * 1.5, 53 + 3.5 * dirn, 50 + s * 5.5, 53 + (m == Mood.sad ? 1 : 0)), _s(const Color(0xFF8E4A1A), 1.4));
      }
      for (final s in [-1.0, 1.0]) {
        for (var i = -1; i <= 1; i++) {
          c.drawLine(Offset(50 + s * 11, 54 + i * 2.2), Offset(50 + s * 23, 52 + i * 4.2), _s(Colors.white.withValues(alpha: 0.9), 1.0));
        }
      }
    }, pivot: const Offset(50, 66));
  }
}
