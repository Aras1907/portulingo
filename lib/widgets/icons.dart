import 'dart:math';

import 'package:flutter/material.dart';

/// The app's own icon set, drawn on a 24x24 grid in the same flat style as the characters.
/// Vector shapes: sharp at any size, the same on every device, and nothing to download.
enum Ic {
  flame, gem, bolt, freeze, home, dumbbell, target, trophy, profile, bag, book, story, books, brain, mic, review, headphones, //
  cards, sound, shuffle, bulb, chest, chestOpen, calendar, medal, crown, star, guitar, sunrise, boat, nata, map, tile, elephant, //
  turtle, cloud, flag,
}

/// Draws [layers] on a 24x24 grid.
class IconArt extends StatelessWidget {
  final List<IconLayer> layers;
  final double size;
  const IconArt(this.layers, {super.key, required this.size});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _IconPainter(layers));
}

class AppIcon extends StatelessWidget {
  final Ic icon;
  final double size;
  const AppIcon(this.icon, {super.key, this.size = 24});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _IconPainter(_art[icon]!));
}

/// An icon on a soft white tile, for coloured cards.
class IconTile extends StatelessWidget {
  final Ic icon;
  final double size;
  final bool dim;
  const IconTile(this.icon, {super.key, this.size = 56, this.dim = false});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: dim ? .45 : 1,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(size * .28)),
          child: AppIcon(icon, size: size * .68),
        ),
      );
}

/// Shield of a weekly league, 0..9.
class LeagueBadge extends StatelessWidget {
  final int tier;
  final Color color;
  final double size;
  const LeagueBadge(this.tier, this.color, {super.key, this.size = 40});

  static const _glyph = [
    'M12 5.6L16.8 11.2L12 16.8L7.2 11.2Z',
    'R8.8 6.4 6.4 9.2 1.6',
    'M5.8 11.4C7.8 8.2 12.4 8 14.6 11L18 8.4V14.4L14.6 11.8C12.4 14.8 7.8 14.6 5.8 11.4Z',
    'M5.2 7.4C8.4 7.4 10.4 8.6 12 10.8C13.6 8.6 15.6 7.4 18.8 7.4C17 9 15 11.2 14 13.2L15.2 16.6L12 14.6L8.8 16.6L10 13.2C9 11.2 7 9 5.2 7.4Z',
    'M9.4 5.6H14.6V7.4C16.8 8.4 17.6 10 17.6 11.8C17.6 14.2 15.8 16 14 16.6H10C8.2 16 6.4 14.2 6.4 11.8C6.4 10 7.2 8.4 9.4 7.4Z',
    'M12 17C7.4 13.8 6.2 11.6 7 9.4C7.9 7 10.8 7 12 9.4C13.2 7 16.1 7 17 9.4C17.8 11.6 16.6 13.8 12 17Z',
    '*12 11.6 5.6',
    '*12 11.6 5.6',
    'M8.6 6.6H15.4L18 10L12 16.8L6 10Z',
    'M5.8 8L9 10.6L12 6L15 10.6L18.2 8L17 15.4H7Z',
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Color.lerp(color, const Color(0xFF000000), .25)!, light = Color.lerp(color, const Color(0xFFFFFFFF), .3)!;
    return CustomPaint(
      size: Size.square(size),
      painter: _IconPainter([
        (dark, 'M12 1L21.4 4V12C21.4 17.6 17.4 21.4 12 23.4C6.6 21.4 2.6 17.6 2.6 12V4Z', 0),
        (color, 'M12 1L21.4 4V11C21.4 16.4 17.4 20 12 21.8C6.6 20 2.6 16.4 2.6 11V4Z', 0),
        (light, 'M12 1L2.6 4V11C2.6 16.4 6.6 20 12 21.8Z', 0),
        (const Color(0xFFFFFFFF), _glyph[tier.clamp(0, 9)], -.8),
      ]),
    );
  }
}

/// One layer: colour, shape, stroke width (0 = filled, negative = filled with rounded edges of that width).
typedef IconLayer = (Color, String, double);

class _IconPainter extends CustomPainter {
  final List<IconLayer> layers;
  _IconPainter(this.layers);

  static final _paths = <String, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    for (final (color, d, w) in layers) {
      final path = _paths[d] ??= _parse(d), paint = Paint()..color = color;
      if (w <= 0) canvas.drawPath(path, paint);
      if (w != 0) {
        canvas.drawPath(
          path,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = w.abs()
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter o) => !identical(o.layers, layers);
}

final _token = RegExp(r'[MLHVCZORE*]|-?\d*\.?\d+');

/// SVG-like path data with absolute M L H V C Z, plus shapes: O cx cy r, E cx cy rx ry, R x y w h radius, * cx cy r (star).
Path _parse(String d) {
  final t = [for (final m in _token.allMatches(d)) m[0]!], p = Path();
  var i = 0, x = 0.0, y = 0.0, cmd = '';
  double n() => double.parse(t[i++]);
  while (i < t.length) {
    if (double.tryParse(t[i]) == null) cmd = t[i++];
    switch (cmd) {
      case 'M':
        p.moveTo(x = n(), y = n());
        cmd = 'L';
      case 'L':
        p.lineTo(x = n(), y = n());
      case 'H':
        p.lineTo(x = n(), y);
      case 'V':
        p.lineTo(x, y = n());
      case 'C':
        p.cubicTo(n(), n(), n(), n(), x = n(), y = n());
      case 'Z':
        p.close();
      case 'O':
        p.addOval(Rect.fromCircle(center: Offset(n(), n()), radius: n()));
      case 'E':
        p.addOval(Rect.fromCenter(center: Offset(n(), n()), width: n() * 2, height: n() * 2));
      case 'R':
        p.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(n(), n(), n(), n()), Radius.circular(n())));
      case '*':
        final cx = n(), cy = n(), r = n();
        p.addPolygon([for (var k = 0; k < 10; k++) Offset(cx + sin(k * pi / 5) * (k.isEven ? r : r * .5), cy - cos(k * pi / 5) * (k.isEven ? r : r * .5))], true);
    }
  }
  return p;
}

const _red = Color(0xFFE5484D), _redD = Color(0xFFB5303A), _blue = Color(0xFF1F6FDB), _blueD = Color(0xFF1654A8), _green = Color(0xFF2FB36B), _greenD = Color(0xFF1F8A50);
const _gold = Color(0xFFFFC53D), _goldD = Color(0xFFD99A0B), _goldL = Color(0xFFFFE08A), _grey = Color(0xFF6C7D9C), _greyL = Color(0xFFA9B7CF), _white = Color(0xFFFFFFFF);
const _wood = Color(0xFFB07A4B), _woodD = Color(0xFF6B4226), _paper = Color(0xFFF6EAD2), _violet = Color(0xFF8E4DDB), _sky = Color(0xFF5CC8F2);

const Map<Ic, List<IconLayer>> _art = {
  Ic.flame: [
    (Color(0xFFF26B21), 'M12.6 1.6C13.2 5.6 19.6 8.6 19.6 15.2C19.6 19.6 16.3 22.6 12 22.6C7.7 22.6 4.4 19.6 4.4 15.4C4.4 12.4 6 10.4 7.2 8.6C7.7 10.2 8.5 11.1 9.6 11.6C9.2 8 10 4.2 12.6 1.6Z', 0),
    (_gold, 'M12.2 11.4C12.8 13.4 15.6 14.6 15.6 17.6C15.6 19.8 14 21.2 12 21.2C10 21.2 8.4 19.8 8.4 17.7C8.4 15.2 10.8 14 12.2 11.4Z', 0),
  ],
  Ic.gem: [
    (Color(0xFF1CA3D9), 'M6.5 3.8H17.5L22 9.8L12 21.6L2 9.8Z', -1),
    (Color(0xFF7FD6F5), 'M6.5 3.8L8.2 9.8H2ZM17.5 3.8L15.8 9.8H22Z', 0),
    (Color(0xFFC9F0FC), 'M8.2 9.8L12 3.8L15.8 9.8Z', 0),
    (Color(0xFF4CC0EA), 'M8.2 9.8L12 21.6L15.8 9.8Z', 0),
  ],
  Ic.bolt: [(_gold, 'M13.8 2L4.8 13.2H10.6L9.4 21.8L19.2 10H13Z', -1.4), (_goldL, 'M12.6 4.2L6.6 11.8H9.4Z', 0)],
  Ic.freeze: [
    (_sky, 'M12 2.5V21.5M3.8 7.2L20.2 16.8M20.2 7.2L3.8 16.8', 2.3),
    (_sky, 'M9.3 4.2L12 6.8L14.7 4.2M9.3 19.8L12 17.2L14.7 19.8M3.7 10.9L7.5 9.4L6.9 5.4M20.3 13.1L16.5 14.6L17.1 18.6M20.3 10.9L16.5 9.4L17.1 5.4M3.7 13.1L7.5 14.6L6.9 18.6', 1.7),
  ],
  Ic.home: [
    (_redD, 'R16.2 3.6 2.8 6 .5', 0),
    (_paper, 'R4.4 9.6 15.2 12 1.8', 0),
    (_red, 'M12 3L21.8 11.2H2.2Z', -1.4),
    (_blue, 'M9.4 21.6V16.4C9.4 14.8 10.5 13.8 12 13.8C13.5 13.8 14.6 14.8 14.6 16.4V21.6Z', 0),
    (_gold, 'O13.3 18 .6', 0),
  ],
  Ic.dumbbell: [(_greyL, 'R6 10.6 12 2.8 1.2', 0), (_blue, 'R5.2 5 3.9 14 1.6R14.9 5 3.9 14 1.6', 0), (_blueD, 'R1.6 7.8 3 8.4 1.3R19.4 7.8 3 8.4 1.3', 0)],
  Ic.target: [
    (_red, 'O11.4 12.6 9.8', 0),
    (_white, 'O11.4 12.6 7', 0),
    (_red, 'O11.4 12.6 4.2', 0),
    (_woodD, 'M11.4 12.6L19 5', 1.8),
    (_gold, 'M17.4 3.6L20 1.4L20.4 3.6L22.6 4L20.4 6.6L17.8 6.2Z', -.6),
  ],
  Ic.trophy: [
    (_goldD, 'M6 5H2.8C2.8 9 4.5 11.4 7.5 12M18 5H21.2C21.2 9 19.5 11.4 16.5 12', 1.9),
    (_goldD, 'R10.7 14.6 2.6 5 .3', 0),
    (_gold, 'M5.8 2.6H18.2V9C18.2 13.2 15.6 15.8 12 15.8C8.4 15.8 5.8 13.2 5.8 9Z', -.8),
    (_goldL, 'R7.6 4.4 2 6.6 1', 0),
    (_blueD, 'R6.8 18.6 10.4 3.4 1.1', 0),
  ],
  Ic.profile: [
    (Color(0xFF9CC4FF), 'O12 12 10.4', 0),
    (_blue, 'M4.6 19.3C5.4 16 8.4 14.4 12 14.4C15.6 14.4 18.6 16 19.4 19.3C17.5 21.2 14.9 22.4 12 22.4C9.1 22.4 6.5 21.2 4.6 19.3Z', 0),
    (Color(0xFFFFD3A8), 'O12 9.4 4.1', 0),
    (_woodD, 'M7.8 9C7.6 6 9.4 4.4 12 4.4C14.6 4.4 16.4 6 16.2 9C15 8.6 14.2 7.8 13.8 7C12.4 8.2 10 8.8 7.8 9Z', 0),
  ],
  Ic.bag: [
    (_violet, 'M8.2 9V6.5C8.2 4.3 9.9 2.7 12 2.7C14.1 2.7 15.8 4.3 15.8 6.5V9', 2),
    (Color(0xFFD6478F), 'M4.6 8H19.4L20.8 20.2C20.9 21.2 20.3 21.8 19.4 21.8H4.6C3.7 21.8 3.1 21.2 3.2 20.2Z', -.8),
    (_white, 'M12 18.8C8.4 16.4 7.6 14.7 8.3 13.2C9 11.7 11.1 11.8 12 13.4C12.9 11.8 15 11.7 15.7 13.2C16.4 14.7 15.6 16.4 12 18.8Z', 0),
  ],
  Ic.book: [(_greenD, 'R3.8 2.2 16.4 19.6 2.4', 0), (_paper, 'R6.4 16.8 13 3.4 1', 0), (_green, 'M6.2 2.2H17.8C19.2 2.2 20.2 3.2 20.2 4.6V16.4H7.4V2.2Z', 0), (_goldL, 'R10.2 5.6 7 3.6 1.1', 0)],
  Ic.story: [
    (_wood, 'R1.4 5.4 21.2 15 1.8', 0),
    (Color(0xFFFFF8E8), 'M3 5.4C6.4 3.6 9.8 3.8 12 5.8V19C9.8 17.4 6.4 17.2 3 18.4Z', 0),
    (Color(0xFFF1E3C6), 'M21 5.4C17.6 3.6 14.2 3.8 12 5.8V19C14.2 17.4 17.6 17.2 21 18.4Z', 0),
    (_greyL, 'M5.2 8.2C7 7.6 8.6 7.7 10 8.4M5.2 11.2C7 10.6 8.6 10.7 10 11.4M5.2 14.2C7 13.6 8.6 13.7 10 14.4', 1.1),
    (_red, 'M16.5 14.8C13.9 12.9 13.4 11.5 13.9 10.4C14.5 9.3 15.9 9.4 16.5 10.6C17.1 9.4 18.5 9.3 19.1 10.4C19.6 11.5 19.1 12.9 16.5 14.8Z', 0),
  ],
  Ic.books: [
    (_red, 'R2.6 4.4 5.2 17 1.2', 0),
    (_blue, 'R8.4 2.4 5.2 19 1.2', 0),
    (_gold, 'M15 6L18.8 5L22 19.6L18.2 20.6Z', -1),
    (_white, 'R2.6 7.4 5.2 1.6 0R8.4 5.6 5.2 1.6 0R8.4 16.6 5.2 1.6 0', 0),
  ],
  Ic.brain: [
    (Color(0xFFF59AB2), 'M11.5 4.2C9.6 2.2 6.4 3 5.8 5.4C3.4 5.8 2.4 8.4 3.6 10.3C1.6 12 1.9 15.3 4.4 16.4C4.6 19.4 8 21 10 19.6C10.6 20.4 11.5 20.1 11.5 19.2Z', 0),
    (Color(0xFFE97C99), 'M12.5 4.2C14.4 2.2 17.6 3 18.2 5.4C20.6 5.8 21.6 8.4 20.4 10.3C22.4 12 22.1 15.3 19.6 16.4C19.4 19.4 16 21 14 19.6C13.4 20.4 12.5 20.1 12.5 19.2Z', 0),
    (Color(0xFFC24E6E), 'M6.4 8.6C8 8.2 9 9.2 9 10.8M5.6 13.6C7.2 12.8 8.8 13.6 8.8 15.4M17.6 8.6C16 8.2 15 9.2 15 10.8M18.4 13.6C16.8 12.8 15.2 13.6 15.2 15.4', 1.2),
  ],
  Ic.mic: [
    (_grey, 'M5 11C5 15 8 17.8 12 17.8C16 17.8 19 15 19 11M12 17.8V21.4M8.4 21.6H15.6', 2),
    (_red, 'R8.2 1.6 7.6 12.8 3.8', 0),
    (Color(0xFFFF9A9D), 'R9.8 3.6 1.7 6 .85', 0),
  ],
  Ic.review: [
    (_green, 'M4.2 11.6C4.4 7.4 7.8 4.2 12 4.2C14.2 4.2 16.2 5 17.6 6.6', 2.8),
    (_green, 'M20.2 3V9.4H13.8Z', -.8),
    (_blue, 'M19.8 12.4C19.6 16.6 16.2 19.8 12 19.8C9.8 19.8 7.8 19 6.4 17.4', 2.8),
    (_blue, 'M3.8 21V14.6H10.2Z', -.8),
  ],
  Ic.headphones: [(_grey, 'M4.2 14V12C4.2 7.3 7.5 3.6 12 3.6C16.5 3.6 19.8 7.3 19.8 12V14', 2.3), (_blue, 'R2 12.4 5.6 8.8 2.2R16.4 12.4 5.6 8.8 2.2', 0), (_blueD, 'R5.8 13.4 1.8 6.8 .9R16.4 13.4 1.8 6.8 .9', 0)],
  Ic.cards: [
    (_violet, 'M8.6 3.4L18.6 2.2L20.8 3.8L22 16L12 17.6Z', -1.4),
    (_white, 'R2.6 5.6 13 16.4 2.2', 0),
    (_blue, 'R2.6 5.6 13 16.4 2.2', 1.5),
    (_gold, '*9.1 13.8 4', -.6),
  ],
  Ic.sound: [(_blue, 'R2 9 3 6 1.5R10.6 2.2 3 19.6 1.5R19 9.4 3 5.2 1.5', 0), (_sky, 'R6.3 5.4 3 13.2 1.5R14.8 6 3 12 1.5', 0)],
  Ic.shuffle: [
    (_green, 'M2.6 6.6H6C10.4 6.6 12 17.4 16.4 17.4H18', 2.5),
    (_green, 'M18 14.2L22 17.4L18 20.6Z', -.8),
    (Color(0xFFF26B21), 'M2.6 17.4H6C10.4 17.4 12 6.6 16.4 6.6H18', 2.5),
    (Color(0xFFF26B21), 'M18 3.4L22 6.6L18 9.8Z', -.8),
  ],
  Ic.bulb: [
    (_gold, 'M12 1.8C7.6 1.8 4.6 5 4.6 8.9C4.6 11.6 6 13.2 7.3 14.7C8.1 15.6 8.5 16.4 8.6 17.4H15.4C15.5 16.4 15.9 15.6 16.7 14.7C18 13.2 19.4 11.6 19.4 8.9C19.4 5 16.4 1.8 12 1.8Z', 0),
    (Color(0xFFFFF1C4), 'E9.2 7.2 1.7 2.3', 0),
    (_grey, 'R8.6 18.3 6.8 1.9 .9R9.7 20.9 4.6 1.7 .8', 0),
  ],
  Ic.chest: [
    (_wood, 'R2.4 10.6 19.2 10.8 1.8', 0),
    (Color(0xFFCB9160), 'M2.4 11C2.4 6.4 4.8 3.8 8 3.8H16C19.2 3.8 21.6 6.4 21.6 11Z', 0),
    (_gold, 'R5.2 4.4 2.4 17 .4R16.4 4.4 2.4 17 .4R2.4 10 19.2 2 .4', 0),
    (_goldD, 'R9.9 8.8 4.2 5.4 1.2', 0),
    (_woodD, 'O12 11 .9R11.5 11 1 2 .4', 0),
  ],
  Ic.chestOpen: [
    (_woodD, 'M3 11L4.6 3H19.4L21 11Z', -.8),
    (_goldL, 'M5 11.4L6.4 5H17.6L19 11.4Z', 0),
    (_goldD, 'O8 10.6 2.2O16 10.6 2.2', 0),
    (_gold, 'O12 9.4 2.8', 0),
    (_wood, 'R2.4 11 19.2 10.4 1.8', 0),
    (_gold, 'R5.2 11 2.4 10.4 .4R16.4 11 2.4 10.4 .4R2.4 11 19.2 1.9 .4', 0),
  ],
  Ic.calendar: [
    (Color(0xFFDCE7F9), 'R2.6 4 18.8 17.8 2.6', 0),
    (_red, 'M5.2 4H18.8C20.3 4 21.4 5.1 21.4 6.6V9.2H2.6V6.6C2.6 5.1 3.7 4 5.2 4Z', 0),
    (_grey, 'R6.8 1.8 2 4.6 1R15.2 1.8 2 4.6 1', 0),
    (_green, 'M8 15.4L10.9 18.2L16.2 12.6', 2.4),
  ],
  Ic.medal: [
    (_blue, 'M5.6 1.6H11L14.4 10H9.4Z', 0),
    (_blueD, 'M18.4 1.6H13L9.6 10H14.6Z', 0),
    (_goldD, 'O12 15.4 7', 0),
    (_gold, 'O12 15.4 5.6', 0),
    (Color(0xFFFFF1C4), '*12 15.4 3.4', -.5),
  ],
  Ic.crown: [(_gold, 'M3 7.4L7.6 11.4L12 4.2L16.4 11.4L21 7.4L19.2 17.4H4.8Z', -1.4), (_goldD, 'R4 18 16 3 1.2', 0), (_red, 'O12 13.8 1.6', 0), (_sky, 'O7.6 14.4 1O16.4 14.4 1', 0)],
  Ic.star: [(_goldD, '*12 13.2 9.6', -2), (_gold, '*12 12.4 9.6', -2)],
  Ic.guitar: [
    (_woodD, 'M11 13L19 5', 2.8),
    (_wood, 'M17.4 4.2L20 1.6L22.4 4L19.8 6.6Z', -1),
    (Color(0xFFE09A4A), 'O8.6 15.4 6.8', 0),
    (_paper, 'O8.6 15.4 2.9', 0),
    (_woodD, 'O8.6 15.4 2', 0),
    (_paper, 'M5.6 18.4L19.4 4.6', .7),
  ],
  Ic.sunrise: [
    (_gold, 'M12 2.2V5M4.8 5.2L6.6 7.2M19.2 5.2L17.4 7.2M1.8 12L4 12.8M22.2 12L20 12.8', 2),
    (_gold, 'M5 16.2C5 12 8 8.8 12 8.8C16 8.8 19 12 19 16.2Z', 0),
    (_blue, 'R1.8 16.2 20.4 2.6 1.3', 0),
    (_sky, 'R5 20 14 2.2 1.1', 0),
  ],
  Ic.boat: [
    (_woodD, 'M12 2V16', 1.4),
    (_paper, 'M13 3C18.4 5 20.2 9 19.4 14.2H13Z', 0),
    (_paper, 'M11 4.8C6.8 6.8 5 10 5 14.2H11Z', 0),
    (_red, 'M15.8 7.2V12.6M13.9 9.9H17.7', 1.6),
    (_wood, 'M2.4 15.6H21.6C21 19.2 18.8 21.6 15.6 21.6H8.4C5.2 21.6 3 19.2 2.4 15.6Z', 0),
    (_woodD, 'R2.2 15 19.6 1.8 .9', 0),
  ],
  Ic.nata: [
    (Color(0xFFE0A04A), 'M2.4 10H21.6L18.8 19.6C18.5 20.6 17.8 21.2 16.8 21.2H7.2C6.2 21.2 5.5 20.6 5.2 19.6Z', 0),
    (Color(0xFFC07F2E), 'M6.8 13L8.2 19.4M12 14V19.6M17.2 13L15.8 19.4', 1.3),
    (Color(0xFFEDB766), 'E12 9.4 10.2 5', 0),
    (Color(0xFFFFD86B), 'E12 9.2 8.4 3.7', 0),
    (Color(0xFF9A5A22), 'E8.8 8.6 1.8 .9E14.6 10.4 2.1 .9E13.6 7.2 1.2 .6', 0),
  ],
  Ic.map: [
    (Color(0xFF9ADBB4), 'M2.2 5.6L8.8 3.2V18.8L2.2 21.2ZM15.2 5.6L21.8 3.2V18.8L15.2 21.2Z', -.8),
    (Color(0xFF6BC48F), 'M8.8 3.2L15.2 5.6V21.2L8.8 18.8Z', -.8),
    (_red, 'M14.6 16.4C11.4 12.8 10 11 10 8.7C10 6.1 12 4.2 14.6 4.2C17.2 4.2 19.2 6.1 19.2 8.7C19.2 11 17.8 12.8 14.6 16.4Z', 0),
    (_white, 'O14.6 8.8 1.8', 0),
  ],
  Ic.tile: [
    (Color(0xFFF4F8FF), 'R2.2 2.2 19.6 19.6 2', 0),
    (_blue, 'M3 9C6.4 9 9 6.4 9 3M21 9C17.6 9 15 6.4 15 3M3 15C6.4 15 9 17.6 9 21M21 15C17.6 15 15 17.6 15 21', 1.5),
    (_blue, 'M12 7L17 12L12 17L7 12Z', 0),
    (_gold, 'O12 12 2', 0),
    (_blueD, 'R2.2 2.2 19.6 19.6 2', 1.5),
  ],
  Ic.elephant: [
    (Color(0xFF8A9BB8), 'M16 10.6C19.2 12.6 17.6 18.2 19.8 19.6C21.2 20.4 21.8 19.2 21.8 18', 3.4),
    (_white, 'M12.8 14.4C13.4 16.8 14.6 18 16.4 18.4C15.8 17 15.8 15.6 16 14Z', 0),
    (Color(0xFF8A9BB8), 'O12 9.8 6.6', 0),
    (_greyL, 'E6.4 10.2 4.8 6.2', 0),
    (Color(0xFFF2BAC8), 'E6.2 10.6 2.7 4', 0),
    (Color(0xFF2B3A55), 'O14.2 8.6 1.1', 0),
  ],
  Ic.turtle: [
    (Color(0xFF8FD9AC), 'O20.2 12.4 2.6R4.8 14 3.6 5 1.7R13.8 14 3.6 5 1.7', 0),
    (_green, 'M2.8 15.4C2.8 9.8 6.6 6 11.2 6C15.8 6 19.4 9.8 19.4 15.4Z', -.8),
    (_greenD, 'M11.2 8.6L14.4 10.6V13.4H8V10.6Z', 0),
    (Color(0xFF2B3A55), 'O20.8 11.8 .6', 0),
  ],
  Ic.cloud: [(Color(0xFF7DB8F7), 'M6.6 19C3.8 19 1.8 17 1.8 14.5C1.8 12.2 3.4 10.4 5.6 10.1C6 6.8 8.6 4.6 11.8 4.6C14.8 4.6 17.2 6.6 17.8 9.4C20.4 9.6 22.2 11.6 22.2 14.2C22.2 17 20.2 19 17.4 19Z', 0), (_white, 'M12 16V10.4M9.4 12.6L12 10L14.6 12.6', 1.9)],
  Ic.flag: [
    (Color(0xFFDA291C), 'R1.6 4.6 20.8 14.8 2.6', 0),
    (Color(0xFF046A38), 'M4.2 4.6H9.8V19.4H4.2C2.7 19.4 1.6 18.3 1.6 16.8V7.2C1.6 5.7 2.7 4.6 4.2 4.6Z', 0),
    (_gold, 'O9.8 12 3.8', 0),
    (Color(0xFFDA291C), 'M7.9 9.9H11.7V12.4C11.7 13.7 10.9 14.4 9.8 14.7C8.7 14.4 7.9 13.7 7.9 12.4Z', 0),
    (_white, 'M8.9 10.8H10.7V12.4C10.7 13.1 10.4 13.4 9.8 13.6C9.2 13.4 8.9 13.1 8.9 12.4Z', 0),
  ],
};
