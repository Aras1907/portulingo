import 'package:flutter/material.dart';

import '../theme.dart';
import 'icons.dart';
import 'picture_art.dart';

/// The picture of a word, written as in data/pictures.dart: emoji, our own drawing or a calendar page,
/// and perhaps a smaller second one in the corner.
class Picture extends StatelessWidget {
  final String picture;
  final double size;
  const Picture(this.picture, {super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final parts = picture.split('+'), box = size * 1.25;
    return ExcludeSemantics(
      child: SizedBox(
        width: parts.length == 1 ? box : box * 1.24,
        height: box,
        child: parts.length == 1
            ? Center(child: _part(parts[0], box))
            : Stack(children: [
                Align(alignment: Alignment.topLeft, child: _part(parts[0], box * .9)),
                Align(alignment: Alignment.bottomRight, child: _part(parts[1], box * .56)),
              ]),
      ),
    );
  }

  Widget _part(String p, double box) => SizedBox.square(
        dimension: box,
        child: switch (p[0]) {
          ':' => Padding(padding: EdgeInsets.all(box * .04), child: IconArt(pictureArt[p.substring(1)]!, size: box * .92)),
          '#' when p.length > 1 => _CalendarPage(p.substring(1), box),
          _ => FittedBox(child: Text(p, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 40, height: 1.15))),
        },
      );
}

class _CalendarPage extends StatelessWidget {
  final String text;
  final double box;
  const _CalendarPage(this.text, this.box);

  @override
  Widget build(BuildContext context) => Container(
        margin: EdgeInsets.all(box * .06),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: const Color(0xFFFFFFFF), borderRadius: BorderRadius.circular(box * .14), border: Border.all(color: const Color(0xFFA9B7CF), width: box * .03)),
        child: Column(children: [
          Container(height: box * .2, color: const Color(0xFFE5484D)),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(box * .05),
              child: Center(child: FittedBox(child: Text(text.replaceAll('|', '\n'), textAlign: TextAlign.center, textScaler: TextScaler.noScaling, style: ts(20, color: const Color(0xFF2F3542), w: FontWeight.w900).copyWith(height: 1)))),
            ),
          ),
        ]),
      );
}
