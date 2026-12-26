import 'dart:math';
import 'package:flutter/material.dart';
import '../data/sounds.dart';
import '../sfx.dart';
import '../theme.dart';
import '../tts.dart';
import '../widgets/chunky.dart';
import '../widgets/icons.dart';
import '../widgets/common.dart';
import '../widgets/mascot_slot.dart';

/// soundTips is ordered: vowels, nasals, consonants.
const _groups = [('Vowels', 0, 10), ('Nasals', 10, 16), ('Consonants', 16, 1 << 20)];

/// Examples can be "ela / mesa"; speak them as a list.
String spoken(SoundTip t) => t.example.replaceAll(' / ', ', ');

class SoundsScreen extends StatelessWidget {
  const SoundsScreen({super.key});

  void _open(BuildContext context, SoundTip t) {
    Speech.speak(spoken(t));
    showSheet(context, (ctx) => SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(t.symbol, style: ts(44, color: C.blue)),
            Text(t.title, style: ts(20)),
            const SizedBox(height: 10),
            Text('${t.example}  ·  ${t.exampleEn}', textAlign: TextAlign.center, style: ts(17, color: C.green)),
            const SizedBox(height: 10),
            Text(t.explanation, style: ts(15, color: C.sub, w: FontWeight.w700, h: 1.4)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Chunky(color: C.blue, edge: C.blueD, onTap: () => Speech.speak(spoken(t)), child: Center(child: Text('NORMAL', style: ts(14, color: Colors.white))))),
              const SizedBox(width: 12),
              Expanded(child: Chunky(color: C.blue, edge: C.blueD, onTap: () => Speech.speak(spoken(t), slow: true), child: Center(child: Text('SLOW', style: ts(14, color: Colors.white))))),
            ]),
          ]),
        ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Sons', style: ts(22))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text('Tap a card to hear it and read how to say it.', style: ts(14, color: C.sub, w: FontWeight.w700)),
          const SizedBox(height: 14),
          BigButton('LEARN THE SOUNDS (QUIZ)', color: C.green, edge: C.greenD, onTap: () => Navigator.push(context, slideUp(const SoundDrill()))),
          for (final (name, a, b) in _groups) ...[
            const SizedBox(height: 14),
            Text(name, style: ts(18)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.5,
              children: [
                for (final t in soundTips.sublist(a, min(b, soundTips.length)))
                  Chunky.outline(
                    onTap: () => _open(context, t),
                    padding: const EdgeInsets.all(10),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(t.symbol, style: ts(24, color: C.blue), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(t.title, style: ts(12), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(t.example, style: ts(12, color: C.sub), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
              ],
            ),
          ],
        ]),
      );
}

/// Listen and pick the word among 3 options, 10 rounds. Local only: no XP.
class SoundDrill extends StatefulWidget {
  const SoundDrill({super.key});
  @override
  State<SoundDrill> createState() => _SoundDrillState();
}

class _SoundDrillState extends State<SoundDrill> {
  static const rounds = 10;
  final rng = Random();
  late final List<String> words = _words();
  late List<String> options;
  late String answer;
  int round = 0, score = 0;
  String? picked;

  List<String> _words() {
    final w = {for (final t in soundTips) t.example.split(' / ').first}.toList()..shuffle(rng);
    return w;
  }

  @override
  void initState() {
    super.initState();
    _setRound();
  }

  @override
  void dispose() {
    Speech.stop();
    super.dispose();
  }

  void _setRound() {
    answer = words[round];
    final others = words.where((w) => w != answer).toList()..shuffle(rng);
    options = [answer, ...others.take(2)]..shuffle(rng);
    picked = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => Speech.speak(answer));
  }

  Future<void> _pick(String o) async {
    if (picked != null) return;
    setState(() => picked = o);
    if (o == answer) {
      score++;
      Sfx.correct();
    } else {
      Sfx.wrong();
    }
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      round++;
      if (round < rounds) _setRound();
    });
  }

  @override
  Widget build(BuildContext context) {
    final over = round >= rounds;
    return Scaffold(
      appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text(over ? 'Done' : 'Round ${round + 1} / $rounds', style: ts(20))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: over
            ? Column(children: [
                const Spacer(),
                MascotSlot(mood: score >= 7 ? MascotMood.cheer : MascotMood.happy, size: 160),
                Text('$score / $rounds', style: ts(44, color: C.green)),
                Text(score >= 7 ? 'Excelente ouvido!' : 'Keep listening, it gets easier.', style: ts(16, color: C.sub)),
                const Spacer(),
                BigButton('DONE', onTap: () => Navigator.pop(context)),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Which word do you hear?', style: ts(20)),
                const SizedBox(height: 20),
                Row(children: [
                  Chunky(color: C.blue, edge: C.blueD, onTap: () => Speech.speak(answer), child: const Icon(Icons.volume_up_rounded, color: Colors.white, size: 36)),
                  const SizedBox(width: 12),
                  Chunky(color: C.blue, edge: C.blueD, onTap: () => Speech.speak(answer, slow: true), child: const IconTile(Ic.turtle, size: 36)),
                ]),
                const SizedBox(height: 24),
                for (final o in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Chunky.outline(
                      width: double.infinity,
                      fill: picked == null ? null : o == answer ? C.greenL : o == picked ? C.redL : null,
                      line: picked == null ? C.line : o == answer ? C.green : o == picked ? C.red : C.line,
                      onTap: () => _pick(o),
                      child: Text(o, style: ts(20)),
                    ),
                  ),
              ]),
      ),
    );
  }
}
