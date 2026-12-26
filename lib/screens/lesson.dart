import 'dart:math';
import 'package:flutter/material.dart';
import '../characters/characters.dart';
import '../logic/checker.dart';
import '../logic/generator.dart';
import '../logic/speech_input.dart';
import '../models.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/exercise_views.dart';
import 'complete.dart';
import 'practice.dart';

/// normal = a path lesson; checkpoint = unit review; legendary = hard unit review (3 mistakes max, no hints);
/// jump = placement test for a later unit (3 mistakes max).
enum LessonMode { normal, checkpoint, legendary, jump }

const maxMistakes = 3;

class LessonScreen extends StatefulWidget {
  final List<Exercise> exercises;
  final String? lessonId; // null = practice session
  final String title;
  final LessonMode mode;
  final int unitIndex; // for checkpoint/legendary/jump
  const LessonScreen({super.key, required this.exercises, required this.lessonId, required this.title, this.mode = LessonMode.normal, this.unitIndex = 0});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final List<Exercise> queue = _filtered();
  late int totalEx = queue.length;
  int maxCombo = 0, wrongs = 0;

  bool get strict => widget.mode == LessonMode.legendary || widget.mode == LessonMode.jump;

  List<Exercise> _filtered() => applyPrefs(
        widget.exercises,
        listening: app.listeningEnabled,
        speaking: app.speakingEnabled && !app.speakingSkipped && !SpeechInput.unavailable,
      );

  @override
  void dispose() {
    SpeechInput.release(); // give the speech model's memory back
    super.dispose();
  }

  final failed = <Exercise>{};
  final start = DateTime.now();
  int idx = 0, solved = 0, combo = 0, correctFirst = 0;
  String? answer, comboMsg;
  Verdict? verdict;
  bool get checked => verdict != null;
  bool get practice => widget.lessonId == null;
  Exercise get ex => queue[idx];

  static const praise = ['Excelente!', 'Muito bem!', 'Ótimo!', 'Perfeito!', 'Fixe!'];

  void check() {
    if (answer == null || checked) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final v = judge(ex, answer!);
    final speaking = ex.type == ExType.speak;
    if (v == Verdict.wrong) {
      Sfx.wrong();
      app.haptic(heavy: true);
      combo = 0;
      comboMsg = null;
      wrongs++;
      if (!speaking) {
        // a missed speaking exercise is never punished
        failed.add(ex);
        queue.add(ex);
        app.addMistake(ex.key);
      }
    } else {
      app.haptic();
      solved++;
      combo++;
      combo >= 2 ? Sfx.combo(combo) : Sfx.correct(); // the chime climbs with each answer in a row
      if (combo > maxCombo) maxCombo = combo;
      if (!failed.contains(ex)) correctFirst++;
      app.clearMistake(ex.key);
      comboMsg = combo >= 8 ? '$combo seguidas! Imparável!' : combo >= 5 ? '$combo seguidas! Está a arder!' : combo >= 3 ? '$combo seguidas!' : null;
    }
    setState(() => verdict = v);
  }

  /// Check, or continue once checked (Enter key).
  void submit() => checked ? next() : check();

  /// "Can't speak now" / recognizer unavailable: drop every remaining speaking exercise.
  void dropSpeaking({required bool rest}) {
    if (rest) app.skipSpeaking();
    final tail = [for (final e in queue.sublist(idx)) if (e.type != ExType.speak) e];
    totalEx = max(1, totalEx - (queue.length - idx - tail.length));
    queue.replaceRange(idx, queue.length, tail);
    if (idx >= queue.length) {
      idx = queue.length;
      _finish();
      return;
    }
    setState(() {
      answer = null;
      verdict = null;
    });
  }

  /// "I KNOW THIS" on a new-word intro: remember the word and drop its remaining exercises.
  void knowWord() {
    final key = ex.key;
    app.markKnown([key]);
    Sfx.tap();
    final tail = [for (final e in queue.sublist(idx)) if (e.key != key || e.type == ExType.match) e];
    totalEx = max(1, totalEx - (queue.length - idx - tail.length));
    queue.replaceRange(idx, queue.length, tail);
    if (idx >= queue.length) {
      idx = queue.length;
      _finish();
      return;
    }
    setState(() {
      answer = null;
      verdict = null;
    });
  }

  Future<void> next() async {
    if (verdict == Verdict.wrong && strict && wrongs > maxMistakes) {
      await showModalBottomSheet<void>(
        context: context,
        isDismissible: false,
        builder: (_) => const _Sheet(title: 'Quase!', body: 'Too many mistakes this time. Review and try again.', primary: 'OK', mood: Mood.sad),
      );
      if (mounted) Navigator.pop(context);
      return;
    }
    if (idx + 1 >= queue.length) return _finish();
    setState(() {
      idx++;
      answer = null;
      verdict = null;
    });
  }

  void _finish() {
    final secs = DateTime.now().difference(start).inSeconds;
    final res = app.finish(widget.lessonId, correctFirst, totalEx, secs, maxCombo: maxCombo, mistakesSession: widget.title == mistakesTitle);
    final u = widget.unitIndex;
    String? headline;
    switch (widget.mode) {
      case LessonMode.legendary:
        app.markLegendary(u);
        headline = 'Unidade lendária!';
      case LessonMode.checkpoint:
        app.markCheckpoint(u);
        headline = 'Unidade revista!';
      case LessonMode.jump:
        app.placeAhead(u);
        headline = 'Salto conseguido!';
      case LessonMode.normal:
    }
    Navigator.pushReplacement(context, slideUp(CompleteScreen(result: res, headline: headline, legendary: widget.mode == LessonMode.legendary)));
  }

  Future<void> quit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final leave = await showModalBottomSheet<bool>(
      context: context,
      builder: (_) => const _Sheet(
        title: 'Tens a certeza?',
        body: "If you quit now you'll lose the progress of this lesson.",
        primary: 'KEEP LEARNING',
        secondary: 'END SESSION',
        mood: Mood.sad,
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (solved / totalEx).clamp(0.0, 1.0);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (!closeHint()) quit();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(children: [
                IconButton(onPressed: quit, icon: Icon(Icons.close_rounded, size: 30, color: C.sub)),
                Expanded(child: _Bar(progress: progress, color: widget.mode == LessonMode.legendary ? const Color(0xFF8E4DDB) : C.green)),
                const SizedBox(width: 12),
                if (strict) Text('🎯 ${max(0, maxMistakes - wrongs)}', style: ts(18, color: C.red)),
              ]),
            ),
            SizedBox(
              height: 20,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
                child: combo >= 2
                    ? Text('🔥 $combo in a row', key: ValueKey(combo), style: ts(15, color: C.yellowD))
                    : const SizedBox.shrink(key: ValueKey(0)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, ?cur]),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(position: Tween(begin: const Offset(.25, 0), end: Offset.zero).animate(a), child: child),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey((idx, identityHashCode(ex))), // not queue.length: a requeue on a wrong answer must not reset the input
                    child: ExerciseView(
                      ex: ex,
                      locked: checked,
                      verdict: verdict,
                      hints: widget.mode != LessonMode.legendary,
                      onSubmit: submit,
                      onKnow: ex.intro && widget.mode == LessonMode.normal && !checked ? knowWord : null,
                      onCantSpeak: () => dropSpeaking(rest: true),
                      onSpeakUnavailable: () => dropSpeaking(rest: false),
                      onAnswer: (a) => setState(() => answer = a),
                    ),
                  ),
                ),
              ),
            ),
            _Bottom(
              verdict: verdict,
              ex: ex,
              comboMsg: comboMsg,
              praise: praise[(solved + idx) % praise.length],
              canCheck: answer != null,
              onCheck: check,
              onNext: next,
              input: answer,
            ),
          ]),
        ),
      ),
    );
  }
}

/// Progress bar with a moving shine.
class _Bar extends StatefulWidget {
  final double progress;
  final Color color;
  const _Bar({required this.progress, required this.color});
  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> with SingleTickerProviderStateMixin {
  late final AnimationController shine = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 16,
          color: C.line,
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: widget.progress),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (_, p, _) => FractionallySizedBox(
              widthFactor: p,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(fit: StackFit.expand, children: [
                  ColoredBox(color: widget.color),
                  Align(alignment: Alignment.topCenter, child: FractionallySizedBox(heightFactor: .3, widthFactor: .9, child: DecoratedBox(decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(4))))),
                  AnimatedBuilder(
                    animation: shine,
                    builder: (_, _) => Align(
                      alignment: Alignment(-1.6 + 3.2 * shine.value, 0),
                      child: FractionallySizedBox(
                        widthFactor: .35,
                        child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0x00FFFFFF), Color(0x55FFFFFF), Color(0x00FFFFFF)]))),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _Bottom extends StatelessWidget {
  final Verdict? verdict;
  final Exercise ex;
  final String? comboMsg, input;
  final String praise;
  final bool canCheck;
  final VoidCallback onCheck, onNext;
  const _Bottom({required this.verdict, required this.ex, required this.comboMsg, required this.praise, required this.canCheck, required this.onCheck, required this.onNext, required this.input});

  @override
  Widget build(BuildContext context) {
    final v = verdict;
    final bad = v == Verdict.wrong;
    if (v == null && ex.type == ExType.match) return const SizedBox(height: 16); // matches complete themselves
    final bg = v == null ? C.bg : (bad ? C.redL : C.greenL);
    final fg = bad ? C.red : C.greenD;
    final pad = MediaQuery.of(context).padding.bottom;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + pad * 0),
      decoration: BoxDecoration(color: bg, border: v == null ? const Border(top: BorderSide(color: C.line, width: 2)) : null),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: v == null
            ? BigButton('CHECK', onTap: canCheck ? onCheck : null)
            : TweenAnimationBuilder<double>(
                key: ValueKey(v),
                tween: Tween(begin: 30, end: 0),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                builder: (_, dy, child) => Transform.translate(offset: Offset(0, dy), child: Opacity(opacity: 1 - dy / 30, child: child)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Icon(bad ? Icons.cancel_rounded : Icons.check_circle_rounded, color: fg, size: 34),
                    const SizedBox(width: 10),
                    Expanded(child: Text(bad ? 'Resposta correta:' : praise, style: ts(22, color: fg))),
                    CharacterView(Cast.galo, mood: bad ? Mood.sad : Mood.happy, size: 56),
                  ]),
                  if (bad) Padding(padding: const EdgeInsets.only(top: 6, left: 44), child: Text(ex.display, style: ts(17, color: C.red, w: FontWeight.w800))),
                  if (v == Verdict.accentsOff)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 44),
                      child: Text('Watch the accents: ${ex.display}', style: ts(15, color: C.greenD, w: FontWeight.w700)),
                    ),
                  if (v == Verdict.typo)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 44),
                      child: Text('You have a typo: ${ex.display}', style: ts(15, color: C.greenD, w: FontWeight.w700)),
                    ),
                  if (!bad && comboMsg != null)
                    Padding(padding: const EdgeInsets.only(top: 6, left: 44), child: Text('🔥 $comboMsg', style: ts(15, color: C.yellowD))),
                  const SizedBox(height: 14),
                  BigButton('CONTINUE', onTap: onNext, color: bad ? C.red : C.green, edge: bad ? C.redD : C.greenD),
                ]),
              ),
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  final String title, body, primary;
  final String? secondary;
  final Mood mood;
  const _Sheet({required this.title, required this.body, required this.primary, this.secondary, this.mood = Mood.sad});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CharacterView(Cast.galo, mood: mood, size: 90),
          const SizedBox(height: 8),
          Text(title, style: ts(24)),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: ts(16, color: C.sub, w: FontWeight.w700)),
          const SizedBox(height: 20),
          BigButton(primary, color: C.blue, edge: C.blueD, onTap: () => Navigator.pop(context, false)),
          if (secondary != null) ...[
            const SizedBox(height: 4),
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(secondary!, style: ts(16, color: C.red))),
          ],
        ]),
      );
}
