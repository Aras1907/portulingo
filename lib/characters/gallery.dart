import 'package:flutter/material.dart';

import 'cast.dart';
import 'view.dart';

/// QA screen: every cast member in every mood.
class CharacterGallery extends StatelessWidget {
  const CharacterGallery({this.boundaryKey, this.cell = 100, super.key});

  final GlobalKey? boundaryKey;
  final double cell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      appBar: AppBar(title: const Text('Characters')),
      body: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: RepaintBoundary(
            key: boundaryKey,
            child: ColoredBox(
              color: const Color(0xFFF4F7FF),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Table(
                  defaultColumnWidth: FixedColumnWidth(cell),
                  columnWidths: const {0: FixedColumnWidth(84)},
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    TableRow(children: [
                      const SizedBox.shrink(),
                      for (final m in Mood.values) Center(child: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                    ]),
                    for (final c in Cast.values)
                      TableRow(children: [
                        Text(c.displayName, style: TextStyle(fontWeight: FontWeight.w800, color: c.color)),
                        for (final m in Mood.values) CharacterView(c, mood: m, size: cell),
                      ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
