import 'package:flutter/material.dart';
import '../data/course.dart';
import '../logic/generator.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/icons.dart';
import 'lesson.dart';

const _modes = [
  (LTMode.dictation, Ic.headphones, 'Ditado', 'Hear a full sentence and type it in Portuguese.', '~5 min', C.blue, C.blueD),
  (LTMode.spelling, Ic.sound, 'Palavras ditadas', 'Hear a word and spell it. Accents matter!', '~4 min', C.green, C.greenD),
  (LTMode.comprehension, Ic.bulb, 'Compreensão', 'Hear a sentence and tap or build its meaning.', '~4 min', C.yellowD, Color(0xFFA9760A)),
  (LTMode.writing, Ic.book, 'Tradução escrita', 'Type translations, English to Portuguese and back.', '~5 min', C.red, C.redD),
  (LTMode.mixed, Ic.shuffle, 'Mistura', 'A bit of everything: hearing and typing.', '~6 min', C.blueD, Color(0xFF0F3C7A)),
];

/// CEFR level of the first unit the learner has not fully completed.
String _currentLevel() {
  for (var i = 0; i < units.length; i++) {
    if (units[i].lessons.any((l) => !app.isDone(l.id))) return cefrOf(i);
  }
  return cefrSections.last.$1;
}

class ListenTypeScreen extends StatefulWidget {
  const ListenTypeScreen({super.key});
  @override
  State<ListenTypeScreen> createState() => _ListenTypeScreenState();
}

class _ListenTypeScreenState extends State<ListenTypeScreen> {
  late final levels = [for (final s in cefrSections) if (lessonsOfLevel(s.$1).any((l) => l.sentences.isNotEmpty)) s.$1];
  Map<String, Set<LTMode>> _left() => {for (final l in levels) l: listenTypeModesLeft(l)};
  late Map<String, Set<LTMode>> left = _left();

  // Words can be marked as known during a session.
  void _refresh() {
    if (mounted) setState(() => left = _left());
  }
  late String level = [_currentLevel(), ...levels].firstWhere((l) => left[l]?.isNotEmpty ?? false, orElse: () => levels.isEmpty ? '' : levels.first);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.bg,
        appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Ouvir e Escrever', style: ts(22))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text('Train your ear and your spelling.', style: ts(15, color: C.sub, w: FontWeight.w700)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, children: [
            for (final l in levels)
              ChoiceChip(label: Text(l, style: ts(15, color: left[l]!.isEmpty ? C.sub : l == level ? Colors.white : C.text)), selected: l == level, selectedColor: C.blue,
                  disabledColor: C.locked, onSelected: left[l]!.isEmpty ? null : (_) => setState(() => level = l)),
          ]),
          const SizedBox(height: 16),
          if (levels.isEmpty) Text('No lessons available yet', style: ts(16, color: C.sub)),
          for (final m in _modes) _mode(m, left[level]?.contains(m.$1) ?? false),
        ]),
      );

  /// Grey when every word or sentence of this kind is already known.
  Widget _mode((LTMode, Ic, String, String, String, Color, Color) m, bool open) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Chunky(
          color: open ? m.$6 : C.locked,
          edge: open ? m.$7 : C.lineD,
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          onTap: !open
              ? null
              : () => Navigator.push(context, slideUp(LessonScreen(exercises: generateListenTypeSession(m.$1, level), lessonId: null, title: m.$3))).then((_) => _refresh()),
          child: Row(children: [
            IconTile(m.$2, size: 50, dim: !open),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.$3, style: ts(20, color: open ? Colors.white : C.sub)),
                Text(open ? m.$4 : 'Nothing left: you know everything here', style: ts(14, color: open ? Colors.white70 : C.sub, w: FontWeight.w700)),
                if (open) Text(m.$5, style: ts(13, color: Colors.white70, w: FontWeight.w800)),
              ]),
            ),
            if (!open) Icon(Icons.check_circle_rounded, color: C.sub, size: 26),
          ]),
        ),
      );
}
