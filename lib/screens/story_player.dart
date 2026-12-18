import 'dart:math';
import 'package:flutter/material.dart';
import '../characters/characters.dart';
import '../data/dictionary.dart';
import '../data/stories.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../state/story_progress.dart';
import '../theme.dart';
import '../tts.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import '../widgets/mascot_slot.dart';

class StoryPlayer extends StatefulWidget {
  final Story story;
  const StoryPlayer({super.key, required this.story});
  @override
  State<StoryPlayer> createState() => _StoryPlayerState();
}

class _StoryPlayerState extends State<StoryPlayer> {
  final scroll = ScrollController();
  // revealed items: int = line index, StoryQuestion = question
  final items = <Object>[];
  int next = 0, speaking = -1, token = 0;
  bool awaitingAnswer = false, finished = false, firstTime = false;
  final englishOn = <int>{};

  Story get s => widget.story;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _advance());
  }

  @override
  void dispose() {
    Speech.stop();
    scroll.dispose();
    super.dispose();
  }

  void _advance() {
    if (awaitingAnswer || finished) return;
    if (next >= s.lines.length) { _finish(); return; }
    final i = next++;
    setState(() => items.add(i));
    final q = [for (final q in s.questions) if (q.afterLine == i) q];
    if (q.isNotEmpty) {
      setState(() {
        items.add(q.first);
        awaitingAnswer = true;
      });
    }
    final my = ++token;
    setState(() => speaking = i);
    Speech.speak(s.lines[i].pt).whenComplete(() {
      if (mounted && token == my) setState(() => speaking = -1);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  Future<void> _finish() async {
    Speech.stop();
    firstTime = await storyProgress.complete(s.id);
    if (firstTime) app.onStoryCompleted(xp: storyXp);
    Sfx.lessonComplete();
    if (mounted) setState(() => finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (finished) return _done(context);
    final last = next >= s.lines.length;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        scrolledUnderElevation: 0,
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        title: Text('${s.emoji} ${s.title}', style: ts(18)),
      ),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: items.length,
            itemBuilder: (_, k) {
              final it = items[k];
              if (it is StoryQuestion) return _QuestionCard(key: ValueKey('q$k'), q: it, onSolved: () => setState(() => awaitingAnswer = false));
              final i = it as int, line = s.lines[i];
              return _LineView(
                key: ValueKey('l$i'),
                line: line,
                talking: speaking == i,
                showEn: englishOn.contains(i),
                onToggleEn: () => setState(() => englishOn.contains(i) ? englishOn.remove(i) : englishOn.add(i)),
                onReplay: () {
                  final my = ++token;
                  setState(() => speaking = i);
                  Speech.speak(line.pt).whenComplete(() {
                    if (mounted && token == my) setState(() => speaking = -1);
                  });
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: BigButton(last ? 'FINISH' : 'CONTINUE', onTap: awaitingAnswer ? null : _advance),
        ),
      ]),
    );
  }

  Widget _done(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Stack(children: [
            Padding(
              padding: const EdgeInsets.all(28),
              child: Column(children: [
                const Spacer(),
                const MascotSlot(mood: MascotMood.cheer, size: 180),
                Text('História concluída!', style: ts(28, color: C.green)),
                const SizedBox(height: 8),
                Text(s.titleEn, style: ts(16, color: C.sub, w: FontWeight.w700)),
                const SizedBox(height: 16),
                Text(firstTime ? '+$storyXp XP' : 'Already completed, no extra XP', style: ts(firstTime ? 34 : 15, color: C.yellowD)),
                const Spacer(),
                BigButton('CONTINUE', onTap: () => Navigator.pop(context)),
              ]),
            ),
            const Positioned.fill(child: Confetti()),
          ]),
        ),
      );
}

class _LineView extends StatefulWidget {
  final StoryLine line;
  final bool talking, showEn;
  final VoidCallback onToggleEn, onReplay;
  const _LineView({super.key, required this.line, required this.talking, required this.showEn, required this.onToggleEn, required this.onReplay});
  @override
  State<_LineView> createState() => _LineViewState();
}

class _LineViewState extends State<_LineView> {
  String? hint;

  void _word(String w) {
    Speech.speak(w.replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), ''));
    setState(() => hint = '$w = ${hintFor(w) ?? '?'}');
  }

  Widget _text(String pt, {Color? color}) => Wrap(spacing: 5, runSpacing: 2, children: [
        for (final w in pt.split(' '))
          GestureDetector(
            onTap: () => _word(w),
            child: Text(w, style: TextStyle(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted, decorationColor: const Color(0xFF8A9BB8), color: color)),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final l = widget.line, narrator = l.speaker.isEmpty;
    final body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _text(l.pt),
      if (widget.showEn) Padding(padding: const EdgeInsets.only(top: 6), child: Text(l.en, style: const TextStyle(color: Color(0xFF7A8AA6), fontSize: 14))),
      if (hint != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(hint!, style: const TextStyle(color: Color(0xFF1F6FDB), fontSize: 14, fontWeight: FontWeight.w800))),
    ]);
    final tools = Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(visualDensity: VisualDensity.compact, onPressed: widget.onReplay, icon: Icon(Icons.volume_up_rounded, color: C.blue)),
      TextButton(onPressed: widget.onToggleEn, child: Text(widget.showEn ? 'HIDE EN' : 'SHOW EN', style: ts(12, color: C.blue))),
    ]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: narrator
          ? Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(16)),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: C.text, fontSize: 16, fontStyle: FontStyle.italic, fontWeight: FontWeight.w600),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [body, Align(alignment: Alignment.centerRight, child: tools)]),
              ),
            )
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                CharacterView(castFromId(l.speaker), mood: widget.talking ? Mood.talking : Mood.idle, size: 76),
                const SizedBox(width: 6),
                Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 12), child: SpeechBubble(child: body))),
              ]),
              Padding(padding: const EdgeInsets.only(left: 70), child: tools),
            ]),
    );
  }
}

class _QuestionCard extends StatefulWidget {
  final StoryQuestion q;
  final VoidCallback onSolved;
  const _QuestionCard({super.key, required this.q, required this.onSolved});
  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  late final (List<String>, int) shuffled = shuffledOptions(widget.q, Random());
  final wrong = <int>{};
  bool solved = false;

  void _pick(int i) {
    if (solved || wrong.contains(i)) return;
    if (i == shuffled.$2) {
      Sfx.correct();
      setState(() => solved = true);
      widget.onSolved();
    } else {
      Sfx.wrong();
      setState(() => wrong.add(i));
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.blueL, border: Border.all(color: C.blue, width: 2), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.q.prompt, style: ts(17)),
          const SizedBox(height: 10),
          for (var i = 0; i < shuffled.$1.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Chunky.outline(
                width: double.infinity,
                fill: solved && i == shuffled.$2 ? C.greenL : wrong.contains(i) ? C.redL : null,
                line: solved && i == shuffled.$2 ? C.green : wrong.contains(i) ? C.red : C.line,
                edge: solved && i == shuffled.$2 ? C.greenD : wrong.contains(i) ? C.redD : C.line,
                onTap: solved || wrong.contains(i) ? null : () => _pick(i),
                child: Text(shuffled.$1[i], style: ts(16)),
              ),
            ),
          if (wrong.isNotEmpty && !solved) Text('Not quite, try again!', style: ts(13, color: C.red)),
        ]),
      );
}
