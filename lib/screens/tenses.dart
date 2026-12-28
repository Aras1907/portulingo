import 'package:flutter/material.dart';
import '../data/verbs.dart';
import '../logic/verb_drill.dart';
import '../theme.dart';
import '../tts.dart';
import '../widgets/chunky.dart';
import 'lesson.dart';

const _colors = {
  Tense.present: (C.green, C.greenD),
  Tense.now: (Color(0xFF0E9F9A), Color(0xFF0A7773)),
  Tense.past: (C.blue, C.blueD),
  Tense.imperfect: (Color(0xFF7A4FD3), Color(0xFF5A35A8)),
  Tense.future: (Color(0xFFE0762B), Color(0xFFB45614)),
  Tense.command: (C.red, C.redD),
  Tense.subjunctive: (Color(0xFFB13FBF), Color(0xFF862E92)),
};

void _drill(BuildContext context, {List<Tense> tenses = const [], Verb? verb, required String title}) =>
    Navigator.push(context, slideUp(LessonScreen(exercises: verbDrill(tenses: tenses, verb: verb), lessonId: null, title: title)));

/// The everyday tenses: what each is for, how the common verbs look in it, and a drill.
class TensesScreen extends StatelessWidget {
  const TensesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Tempos verbais', style: ts(22))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text('The ${Tense.values.length} tenses you need most, with ${verbs.length} everyday verbs.', style: ts(15, color: C.sub, w: FontWeight.w700)),
          const SizedBox(height: 14),
          BigButton('MIXED PRACTICE', onTap: () => _drill(context, title: 'Tempos verbais')),
          const SizedBox(height: 18),
          for (final t in Tense.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Chunky(
                color: _colors[t]!.$1,
                edge: _colors[t]!.$2,
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                onTap: () => Navigator.push(context, slideUp(TenseScreen(tense: t))),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.name, style: ts(19, color: Colors.white)),
                      Text(t.en, style: ts(14, color: Colors.white, w: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(t.example, style: ts(14, color: Colors.white, w: FontWeight.w600)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 30),
                ]),
              ),
            ),
        ]),
      );
}

/// One tense: its use, and the forms of any everyday verb.
class TenseScreen extends StatefulWidget {
  final Tense tense;
  const TenseScreen({super.key, required this.tense});
  @override
  State<TenseScreen> createState() => _TenseScreenState();
}

class _TenseScreenState extends State<TenseScreen> {
  Verb verb = verbs.firstWhere((v) => v.pt == 'falar');

  @override
  void dispose() {
    Speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tense, command = t == Tense.command, forms = verb.forms(t);
    final (color, dark) = _colors[t]!;
    return Scaffold(
      appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text(t.name, style: ts(20))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text(t.use, style: ts(16, w: FontWeight.w700, h: 1.35)),
        const SizedBox(height: 12),
        _line(t.example, t.exampleEn),
        const SizedBox(height: 18),
        BigButton('PRACTISE THIS TENSE', color: color, edge: dark, onTap: () => _drill(context, tenses: [t], title: t.name)),
        const SizedBox(height: 22),
        Text('Choose a verb', style: ts(18)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final v in verbs)
            if (v.forms(t).isNotEmpty)
              ChoiceChip(
                label: Text(v.pt, style: ts(15, color: v == verb ? Colors.white : C.text)),
                selected: v == verb,
                showCheckmark: false,
                selectedColor: color,
                onSelected: (_) => setState(() => verb = v),
              ),
        ]),
        const SizedBox(height: 16),
        Text('${verb.pt}: to ${verb.en}', style: ts(18)),
        const SizedBox(height: 8),
        for (var i = 0; i < forms.length; i++) _form(command ? const ['tu', 'o senhor / a senhora'][i] : persons[i], forms[i], !command),
      ]),
    );
  }

  Widget _line(String pt, String en) => Chunky.outline(
        width: double.infinity,
        onTap: () => Speech.speak(pt),
        child: Row(children: [
          const Icon(Icons.volume_up_rounded, color: C.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(pt, style: ts(17)),
              Text(en, style: ts(14, color: C.sub, w: FontWeight.w700)),
            ]),
          ),
        ]),
      );

  Widget _form(String who, String form, bool withPerson) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Chunky.outline(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          onTap: () => Speech.speak(withPerson ? '${who.split(' / ').first} $form' : form),
          child: Row(children: [
            Expanded(flex: 2, child: Text(who, style: ts(15, color: C.sub))),
            Expanded(flex: 3, child: Text(form, style: ts(18))),
            const Icon(Icons.volume_up_rounded, color: C.blue, size: 22),
          ]),
        ),
      );
}
