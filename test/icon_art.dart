import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Launcher icon art on a 100x100 canvas, made to read at 48 pixels: Galo close up, over an azulejo.
/// Laid out for Android's adaptive icons: the middle 66.7 units are visible, and everything that matters
/// sits inside the centre circle of 61 units. Other icons zoom in on that middle part.
const _black = Color(0xFF22222B), _red = Color(0xFFE23B32), _green = Color(0xFF12894F), _gold = Color(0xFFFFC53D), _white = Color(0xFFFFFFFF);

Paint _f(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void paintIconBackground(Canvas c) {
  const r = Rect.fromLTWH(0, 0, 100, 100);
  c.drawRect(r, Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 100), const [Color(0xFF4A9BFF), Color(0xFF1A62CC)]));
  c.save();
  c.clipRect(r);
  final line = _s(const Color(0x30FFFFFF), 2.2);
  for (final x in [16.7, 83.3]) {
    for (final y in [16.7, 83.3]) {
      c.drawCircle(Offset(x, y), 22, line);
      c.drawCircle(Offset(x, y), 14, line);
      c.drawCircle(Offset(x, y), 5, _f(const Color(0x30FFFFFF)));
    }
  }
  c.restore();
}

/// [mono] draws one white shape with the details cut out, for Android's themed icons.
void paintIconGalo(Canvas c, {bool mono = false}) {
  if (mono) c.saveLayer(null, Paint());
  Paint fill(Color col) => _f(mono ? _white : col);
  Paint cut(Color col) => mono ? (Paint()..blendMode = BlendMode.clear) : _f(col);

  // tail feathers fanned out behind the head
  for (final (deg, col, tip) in [(-74.0, _red, _gold), (74.0, _red, _gold), (-47.0, _green, _white), (47.0, _green, _white)]) {
    c.save();
    c.translate(50, 60);
    c.rotate(deg * pi / 180);
    final feather = Path()
      ..moveTo(-3, 0)
      ..cubicTo(-10, -14, -8, -29, 0, -35)
      ..cubicTo(8, -29, 10, -14, 3, 0)
      ..close();
    c.drawPath(feather, fill(col));
    if (mono) {
      c.drawPath(feather, _s(_white, 1)..blendMode = BlendMode.clear);
    } else {
      c.drawCircle(const Offset(0, -26), 3.2, _f(tip));
    }
    c.restore();
  }
  // body, running off the bottom edge
  final body = Path()
    ..moveTo(50, 40)
    ..cubicTo(66, 44, 79, 66, 80, 101)
    ..lineTo(20, 101)
    ..cubicTo(21, 66, 34, 44, 50, 40)
    ..close();
  if (mono) c.drawPath(body, _s(_white, 3)..blendMode = BlendMode.clear);
  c.drawPath(body, fill(_black));
  // comb
  for (final (x, y, r) in [(41.5, 28.5, 5.6), (50.0, 25.0, 6.8), (58.5, 28.5, 5.6)]) {
    c.drawCircle(Offset(x, y), r, fill(_red));
  }
  // head
  if (mono) c.drawCircle(const Offset(50, 46), 20, _s(_white, 2.4)..blendMode = BlendMode.clear);
  c.drawCircle(const Offset(50, 46), 19.2, fill(_black));
  for (final side in [-1.0, 1.0]) {
    if (!mono) c.drawOval(Rect.fromCenter(center: Offset(50 + side * 14, 53), width: 7, height: 4.6), _f(const Color(0xCCF0606E)));
    c.drawOval(Rect.fromCenter(center: Offset(50 + side * 8.2, 43.4), width: 11.6, height: 13.4), cut(_white));
    c.drawOval(Rect.fromCenter(center: Offset(50 + side * 7.4, 44), width: 6.6, height: 8.2), fill(_black));
    if (!mono) c.drawCircle(Offset(50 + side * 7.4 - 1.2, 41.8), 1.5, _f(_white));
  }
  // wattle and beak
  c.drawOval(Rect.fromCenter(center: const Offset(50, 61.4), width: 6.6, height: 8), cut(_red));
  c.drawPath(
    Path()
      ..moveTo(42.6, 50.6)
      ..quadraticBezierTo(50, 45.6, 57.4, 50.6)
      ..quadraticBezierTo(55.4, 57, 50, 60)
      ..quadraticBezierTo(44.6, 57, 42.6, 50.6)
      ..close(),
    cut(const Color(0xFFFFA62B)),
  );
  if (!mono) c.drawPath(Path()..moveTo(43.6, 52.2)..quadraticBezierTo(50, 55, 56.4, 52.2), _s(const Color(0xFFD97A0E), 1.1));
  // the painted heart of the Barcelos rooster
  final heart = Path()
    ..moveTo(50, 80.4)
    ..cubicTo(38.8, 74, 40.4, 66.4, 45.7, 66.6)
    ..cubicTo(48.1, 66.7, 49.4, 68, 50, 69.6)
    ..cubicTo(50.6, 68, 51.9, 66.7, 54.3, 66.6)
    ..cubicTo(59.6, 66.4, 61.2, 74, 50, 80.4)
    ..close();
  if (mono) {
    c.drawPath(heart, cut(_red));
  } else {
    c.drawPath(heart, _s(_white, 2.4));
    c.drawPath(heart, _f(_red));
  }
  if (mono) c.restore();
}

/// A finished square icon. [zoom] 1.5 shows exactly what Android's launcher shows; maskable web icons need more margin.
void paintIcon(Canvas c, double size, {double zoom = 1.5, double radius = 0}) {
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size, size), Radius.circular(size * radius)));
  c.scale(size / 100);
  c.translate(50, 50);
  c.scale(zoom);
  c.translate(-50, -50);
  paintIconBackground(c);
  paintIconGalo(c);
  c.restore();
}
