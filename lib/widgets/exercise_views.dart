import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../characters/characters.dart';
import '../data/dictionary.dart';
import '../logic/checker.dart';
import '../logic/mistakes.dart';
import '../logic/speech_input.dart';
import '../models.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../tts.dart';
import 'chunky.dart';
import 'icons.dart';
import 'picture.dart';

typedef OnAnswer = void Function(String? answer);

/// Ink colour for text inside speech bubbles (bubbles stay white in both themes).
const bubbleInk = Color(0xFF23304A);

const _cast = [Cast.lurdes, Cast.tiago, Cast.ines, Cast.manuel, Cast.rita, Cast.galo];

/// Deterministic cast member for a sentence.
Cast castFor(String s, [int shift = 0]) {
  var h = 0;
  for (final c in s.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return _cast[(h + shift) % _cast.length];
}

class ExerciseView extends StatelessWidget {
  final Exercise ex;
  final bool locked, hints;
  final Verdict? verdict;
  final OnAnswer onAnswer;
  final VoidCallback? onSubmit, onCantSpeak, onSpeakUnavailable, onKnow;
  const ExerciseView({
    super.key,
    required this.ex,
    required this.locked,
    required this.verdict,
    required this.onAnswer,
    this.hints = true,
    this.onSubmit,
    this.onCantSpeak,
    this.onSpeakUnavailable,
    this.onKnow,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final small = box.maxHeight < 470;
        final head = Padding(
          padding: EdgeInsets.only(bottom: small ? 8 : 16),
          child: Text(ex.prompt, style: ts(small ? 20 : 24)),
        );
        final v = _Ctx(ex: ex, locked: locked, verdict: verdict, onAnswer: onAnswer, head: head, hints: hints, charSize: small ? 58 : 84, onKnow: onKnow);
        switch (ex.type) {
          case ExType.pick:
          case ExType.listenPick:
          case ExType.blank:
          case ExType.chat:
            return _Pick(c: v);
          case ExType.bank:
          case ExType.tapHear:
            return _Bank(c: v);
          case ExType.match:
            return _Match(c: v, onSubmit: onSubmit);
          case ExType.listenType:
          case ExType.type:
            return _TypeIn(c: v, onSubmit: onSubmit);
          case ExType.speak:
            return _Speak(c: v, onCantSpeak: onCantSpeak, onUnavailable: onSpeakUnavailable);
        }
      });
}

class _Ctx {
  final Exercise ex;
  final bool locked, hints;
  final Verdict? verdict;
  final OnAnswer onAnswer;
  final Widget head;
  final double charSize;
  final VoidCallback? onKnow;
  const _Ctx({required this.ex, required this.locked, required this.verdict, required this.onAnswer, required this.head, required this.hints, required this.charSize, this.onKnow});
}

// ---------- characters + hints ----------

/// A cast member with a speech bubble. Talks while TTS plays, reacts to the verdict.
class Talker extends StatelessWidget {
  final Cast cast;
  final Widget child;
  final Verdict? verdict;
  final double size;
  final bool right;
  const Talker({super.key, required this.cast, required this.child, this.verdict, this.size = 84, this.right = false});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: Speech.speaking,
        builder: (_, talking, _) {
          final mood = verdict != null ? (verdict == Verdict.wrong ? Mood.sad : Mood.happy) : (talking ? Mood.talking : Mood.idle);
          final who = CharacterView(cast, mood: mood, size: size);
          final bubble = Flexible(child: SpeechBubble(tailLeft: !right, child: child));
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: right ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: right ? [bubble, who] : [who, bubble],
          );
        },
      );
}

OverlayEntry? _popover;

/// Closes the word-hint popover if one is open; true when something was closed (back button).
bool closeHint() {
  final e = _popover;
  _popover = null;
  if (e == null || !e.mounted) return false;
  e.remove();
  return true;
}

void _showHint(BuildContext context, String word, Offset at) {
  final clean = word.replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '');
  if (clean.isEmpty) return;
  Sfx.tap();
  Speech.speak(clean);
  closeHint();
  final hint = hintFor(clean);
  if (hint == null) return;
  final overlay = Overlay.of(context);
  late OverlayEntry e;
  e = OverlayEntry(builder: (ctx) {
    final w = MediaQuery.sizeOf(ctx).width;
    return Stack(children: [
      Positioned(
        left: (at.dx - 90).clamp(8.0, w - 188),
        top: (at.dy - 74).clamp(30.0, 2000.0),
        width: 180,
        // no barrier: any tap outside closes it and still reaches whatever was tapped
        child: TapRegion(
          onTapOutside: (_) => closeHint(),
          child: IgnorePointer(
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: C.text,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(clean, style: ts(13, color: C.bg.withValues(alpha: .7), w: FontWeight.w700)),
                Text(hint, textAlign: TextAlign.center, style: ts(16, color: C.bg)),
              ]),
            ),
          ),
        ),
        ),
      ),
    ]);
  });
  _popover = e;
  overlay.insert(e);
  Timer(const Duration(milliseconds: 2800), () {
    if (_popover == e) closeHint();
  });
}

/// Portuguese text whose words are tappable (dotted underline): speaks the word and shows a gloss.
class HintText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final bool enabled;
  const HintText(this.text, {super.key, required this.style, this.enabled = true});
  @override
  State<HintText> createState() => _HintTextState();
}

class _HintTextState extends State<HintText> {
  final _rec = <TapGestureRecognizer>[];

  void _clear() {
    for (final r in _rec) {
      r.dispose();
    }
    _rec.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return Text(widget.text, style: widget.style);
    _clear();
    final spans = <InlineSpan>[];
    for (final part in widget.text.split(RegExp(r'(?<=\s)|(?=\s)'))) {
      if (!RegExp(r'\p{L}', unicode: true).hasMatch(part)) {
        spans.add(TextSpan(text: part));
        continue;
      }
      final r = TapGestureRecognizer()..onTapUp = (d) => _showHint(context, part, d.globalPosition);
      _rec.add(r);
      spans.add(TextSpan(
        text: part,
        recognizer: r,
        style: TextStyle(
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: widget.style.color?.withValues(alpha: .6),
          decorationThickness: 1.6,
        ),
      ));
    }
    return Text.rich(TextSpan(children: spans, style: widget.style));
  }
}

class SpeakerButton extends StatelessWidget {
  final String text;
  final bool big;
  const SpeakerButton(this.text, {super.key, this.big = false});
  @override
  Widget build(BuildContext context) {
    final s = big ? 72.0 : 44.0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Chunky(
        circle: true,
        width: s,
        height: s,
        padding: EdgeInsets.zero,
        onTap: () => Speech.speak(text),
        // Lights up while this phrase is playing.
        child: ValueListenableBuilder<String?>(
          valueListenable: Speech.current,
          builder: (_, now, _) => Icon(now == text ? Icons.graphic_eq_rounded : Icons.volume_up_rounded, color: now == text ? const Color(0xFFFFE066) : Colors.white, size: big ? 38 : 24),
        ),
      ),
      const SizedBox(width: 10),
      Chunky(
        width: s * .7,
        height: s * .7,
        circle: true,
        padding: EdgeInsets.zero,
        color: C.blueL,
        edge: C.lineD,
        onTap: () => Speech.speak(text, slow: true),
        child: AppIcon(Ic.turtle, size: big ? 32 : 21),
      ),
    ]);
  }
}

mixin _AutoSpeak<T extends StatefulWidget> on State<T> {
  void autoSpeak(String? t) {
    if (t != null) WidgetsBinding.instance.addPostFrameCallback((_) => Speech.speak(t));
  }
}

BoxDecoration _box() => BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(16));

// ---------- pick / listenPick / blank / chat ----------

class _Pick extends StatefulWidget {
  final _Ctx c;
  const _Pick({required this.c});
  @override
  State<_Pick> createState() => _PickState();
}

class _PickState extends State<_Pick> with _AutoSpeak {
  String? sel;
  _Ctx get c => widget.c;
  @override
  void initState() {
    super.initState();
    if (c.ex.type == ExType.listenPick || c.ex.type == ExType.chat) autoSpeak(c.ex.speak);
  }

  Widget tile(String o) {
    final on = sel == o;
    final done = c.locked && on;
    final good = done && c.verdict != Verdict.wrong;
    final fill = done ? (good ? C.greenL : C.redL) : (on ? C.blueL : C.card);
    final line = done ? (good ? C.green : C.red) : (on ? C.blue : C.line);
    final edge = done ? (good ? C.greenD : C.redD) : (on ? C.blueD : C.line);
    final emoji = c.ex.emojiOptions;
    final wide = MediaQuery.sizeOf(context).width > 600; // the bigger one-row picture cards
    final li = c.ex.options.indexOf(o);
    final label = emoji && li >= 0 && li < c.ex.labels.length ? c.ex.labels[li] : null;
    return Chunky.outline(
      fill: fill,
      line: line,
      edge: edge,
      width: double.infinity,
      onTap: c.locked
          ? null
          : () {
              Sfx.tap();
              if (c.ex.type == ExType.listenPick) Speech.speak(o);
              setState(() => sel = o);
              c.onAnswer(o);
            },
      padding: EdgeInsets.symmetric(vertical: emoji ? 8 : 14, horizontal: emoji ? 8 : 16),
      child: Center(
        child: emoji
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                Picture(o, size: wide ? 72 : 40),
                if (label != null) Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: ts(wide ? 17 : 13, color: on ? C.blueD : C.sub, w: FontWeight.w700)),
              ])
            : Text(o, textAlign: TextAlign.center, style: ts(19, color: on ? (done ? (good ? C.greenD : C.redD) : C.blueD) : C.text)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = c.ex;
    final ink = ts(20, color: bubbleInk, w: FontWeight.w800);
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (ex.intro) _NewWord(onKnow: c.locked ? null : c.onKnow),
        c.head,
        if (ex.type == ExType.listenPick)
          Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: SpeakerButton(ex.speak!, big: true)))
        else if (ex.type == ExType.blank)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Talker(
              cast: castFor(ex.key),
              size: c.charSize,
              verdict: c.verdict,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                // The recording says the missing word, so it comes after the answer; the meaning is the clue.
                if (c.locked) ...[SpeakerButton(ex.speak!), const SizedBox(width: 10)],
                Flexible(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    HintText(ex.sentence!, style: ink, enabled: c.hints),
                    if (ex.gloss != null) Text(ex.gloss!, style: ts(14, color: const Color(0xFF66768F), w: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
          )
        else if (ex.type == ExType.chat) ...[
          Talker(
            cast: castFor(ex.key),
            size: c.charSize,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              HintText(ex.sentence!, style: ink, enabled: c.hints),
              if (ex.gloss != null) Text(ex.gloss!, style: ts(14, color: const Color(0xFF7A8AA6), w: FontWeight.w600)),
            ]),
          ),
          Talker(
            cast: castFor(ex.key, 1),
            size: c.charSize,
            right: true,
            verdict: c.verdict,
            child: Text(sel ?? '…', style: ts(20, color: sel == null ? const Color(0xFF9AA7BF) : bubbleInk, w: FontWeight.w800)),
          ),
          const SizedBox(height: 8),
        ] else if (ex.type == ExType.pick && ex.speak != null && !ex.emojiOptions)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: SpeakerButton(ex.speak!)),
        if (ex.emojiOptions)
          GridView.count(
            // Wide screens: all picture cards in one row, like a website.
            crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? ex.options.length.clamp(2, 4) : 2,
            shrinkWrap: true,
            mainAxisSpacing: 8,
            crossAxisSpacing: 12,
            childAspectRatio: MediaQuery.sizeOf(context).width > 600 ? 0.9 : 1.2,
            physics: const NeverScrollableScrollPhysics(),
            children: [for (final o in ex.options) tile(o)],
          )
        else
          for (final o in ex.options) Padding(padding: const EdgeInsets.only(bottom: 6), child: tile(o)),
      ]),
    );
  }
}

class _NewWord extends StatelessWidget {
  final VoidCallback? onKnow;
  const _NewWord({this.onKnow});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xFF7B5CE0), borderRadius: BorderRadius.circular(20)),
            child: Text('NEW WORD', style: ts(12, color: Colors.white).copyWith(letterSpacing: 1)),
          ),
          const Spacer(),
          if (onKnow != null) TextButton(onPressed: onKnow, child: Text('I KNOW THIS', style: ts(13, color: C.blue))),
        ]),
      );
}

// ---------- word bank (bank, tapHear) ----------

class _Bank extends StatefulWidget {
  final _Ctx c;
  const _Bank({required this.c});
  @override
  State<_Bank> createState() => _BankState();
}

class _BankState extends State<_Bank> with _AutoSpeak {
  final chosen = <int>[];
  _Ctx get c => widget.c;

  @override
  void initState() {
    super.initState();
    if (c.ex.type == ExType.tapHear) autoSpeak(c.ex.speak);
  }

  void toggle(int i) {
    if (c.locked) return;
    Sfx.tap();
    setState(() => chosen.contains(i) ? chosen.remove(i) : chosen.add(i));
    c.onAnswer(chosen.isEmpty ? null : chosen.map((k) => c.ex.options[k]).join(' '));
  }

  Widget chip(int i, {required bool inAnswer}) {
    final t = c.ex.options[i];
    // Tiles slide between the bank (below) and the answer line (above).
    return TweenAnimationBuilder<double>(
      key: ValueKey('c$i$inAnswer'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (_, p, child) => Opacity(
        opacity: (.3 + .7 * p).clamp(0, 1),
        child: Transform.translate(offset: Offset(0, (1 - p) * (inAnswer ? 46 : -46)), child: child),
      ),
      child: Chunky.outline(
        onTap: c.locked ? null : () => toggle(i),
        radius: 12,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(t, style: ts(18, w: FontWeight.w800)),
      ),
    );
  }

  Widget slot(int i) => Stack(children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: DecoratedBox(decoration: BoxDecoration(color: C.locked, borderRadius: BorderRadius.circular(12))),
          ),
        ),
        Opacity(
          opacity: 0,
          child: Chunky.outline(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), radius: 12, child: Text(c.ex.options[i], style: ts(18, w: FontWeight.w800))),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final ex = c.ex;
    final ink = ts(19, color: bubbleInk, w: FontWeight.w800);
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        c.head,
        Talker(
          cast: castFor(ex.key),
          size: c.charSize,
          verdict: c.verdict,
          child: ex.type == ExType.tapHear
              ? SpeakerButton(ex.speak!)
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  if (ex.speak != null) ...[SpeakerButton(ex.speak!), const SizedBox(width: 10)],
                  Flexible(child: ex.speak != null ? HintText(ex.sentence!, style: ink, enabled: c.hints) : Text(ex.sentence!, style: ink)),
                ]),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 110),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 4),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line, width: 2), bottom: BorderSide(color: C.line, width: 2))),
            child: Wrap(spacing: 8, runSpacing: 6, children: [for (final i in chosen) chip(i, inAnswer: true)]),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [for (var i = 0; i < ex.options.length; i++) chosen.contains(i) ? slot(i) : chip(i, inAnswer: false)],
          ),
        ),
      ]),
    );
  }
}

// ---------- match ----------

class _Match extends StatefulWidget {
  final _Ctx c;
  final VoidCallback? onSubmit;
  const _Match({required this.c, this.onSubmit});
  @override
  State<_Match> createState() => _MatchState();
}

class _MatchState extends State<_Match> {
  late final left = [for (final p in widget.c.ex.pairs) p.$1]..shuffle();
  late final right = [for (final p in widget.c.ex.pairs) p.$2]..shuffle();
  final done = <String>{};
  String? l, r, bad;
  bool get won => done.length == widget.c.ex.pairs.length * 2;

  void tap(String text, bool isLeft) {
    if (bad != null) return;
    Sfx.tap();
    if (isLeft) Speech.speak(text);
    setState(() => isLeft ? l = text : r = text);
    if (l != null && r != null) {
      final ok = widget.c.ex.pairs.any((p) => p.$1 == l && p.$2 == r);
      if (ok) {
        Sfx.match();
        setState(() {
          done..add(l!)..add(r!);
          l = r = null;
        });
        if (won) {
          widget.c.onAnswer('ok');
          // brief celebration (tiles turn green), then check automatically
          Timer(const Duration(milliseconds: 700), () {
            if (mounted) widget.onSubmit?.call();
          });
        }
      } else {
        app.haptic(heavy: true); // wrong pair costs nothing, it just flashes red
        setState(() => bad = '$l|$r');
        Timer(const Duration(milliseconds: 450), () {
          if (mounted) setState(() => l = r = bad = null);
        });
      }
    }
  }

  Widget tile(String t, bool isLeft) {
    final isDone = done.contains(t);
    final on = (isLeft ? l : r) == t;
    final isBad = bad != null && on;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      opacity: isDone && !won ? .15 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Chunky.outline(
          fill: won ? C.greenL : isBad ? C.redL : (on ? C.blueL : C.card),
          line: won ? C.green : isBad ? C.red : (on ? C.blue : C.line),
          edge: won ? C.greenD : isBad ? C.redD : (on ? C.blueD : C.line),
          onTap: isDone ? null : () => tap(t, isLeft),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: Text(t, textAlign: TextAlign.center, style: ts(16, w: FontWeight.w800, color: isBad ? C.redD : null)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          widget.c.head,
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [for (final t in left) tile(t, true)])),
            const SizedBox(width: 12),
            Expanded(child: Column(children: [for (final t in right) tile(t, false)])),
          ]),
        ]),
      );
}

// ---------- typing ----------

class _TypeIn extends StatefulWidget {
  final _Ctx c;
  final VoidCallback? onSubmit;
  const _TypeIn({required this.c, this.onSubmit});
  @override
  State<_TypeIn> createState() => _TypeInState();
}

class _TypeInState extends State<_TypeIn> with _AutoSpeak {
  final ctrl = TextEditingController();
  final focus = FocusNode();
  final fieldKey = GlobalKey();
  _Ctx get c => widget.c;

  @override
  void initState() {
    super.initState();
    if (c.ex.type == ExType.listenType) autoSpeak(c.ex.speak);
    focus.addListener(() {
      if (!focus.hasFocus) return;
      // wait for the keyboard to resize the view, then bring the field into sight
      Future.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        final ctx = fieldKey.currentContext;
        if (ctx != null && ctx.mounted) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 200), alignment: .5);
      });
    });
  }

  @override
  void dispose() {
    ctrl.dispose();
    focus.dispose();
    super.dispose();
  }

  void _insert(String ch) {
    final v = ctrl.value, sel = v.selection;
    final a = sel.isValid ? sel.start : v.text.length, z = sel.isValid ? sel.end : v.text.length;
    final text = v.text.replaceRange(a, z, ch);
    ctrl.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: a + ch.length));
    c.onAnswer(text.trim().isEmpty ? null : text);
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final ex = c.ex;
    final en = ex.prompt == typeEnPrompt;
    OutlineInputBorder b(Color col) => OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: col, width: 2));
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        c.head,
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Talker(
            cast: castFor(ex.key),
            size: c.charSize,
            verdict: c.verdict,
            child: ex.type == ExType.listenType
                ? SpeakerButton(ex.speak!)
                : Text(ex.sentence!, style: ts(20, color: bubbleInk, w: FontWeight.w800)),
          ),
        ),
        TextField(
          key: fieldKey,
          controller: ctrl,
          focusNode: focus,
          enabled: !c.locked,
          autofocus: true,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          minLines: 1,
          maxLines: 3,
          scrollPadding: const EdgeInsets.only(bottom: 120),
          textCapitalization: TextCapitalization.sentences,
          style: ts(20, w: FontWeight.w700),
          decoration: InputDecoration(
            hintText: en ? 'Type in English' : 'Type in Portuguese',
            hintStyle: ts(18, color: C.lineD, w: FontWeight.w600),
            filled: true,
            fillColor: C.card,
            border: b(C.line),
            enabledBorder: b(C.line),
            focusedBorder: b(C.blue),
          ),
          onChanged: (t) => c.onAnswer(t.trim().isEmpty ? null : t),
          onSubmitted: (_) => widget.onSubmit?.call(),
        ),
        if (!en)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final ch in accentKeys)
                Material(
                  color: C.blueL,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    key: ValueKey('accent-$ch'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: c.locked ? null : () => _insert(ch),
                    child: SizedBox(width: 38, height: 40, child: Center(child: Text(ch, style: ts(20, color: C.blue)))),
                  ),
                ),
            ]),
          ),
        const SizedBox(height: 16),
      ]),
    );
  }
}

const accentKeys = ['á', 'à', 'â', 'ã', 'ç', 'é', 'ê', 'í', 'ó', 'ô', 'õ', 'ú'];

// ---------- speaking ----------

/// What a missed word sounded like, what that means, and how to say the right one.
class _MistakeCard extends StatelessWidget {
  final Mistake m;
  const _MistakeCard(this.m);

  Widget _word(String label, String word, String? meaning, Color color) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Speech.speak(word, slow: true),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Row(children: [
              Icon(Icons.volume_up_rounded, color: color, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: ts(13, color: C.sub, w: FontWeight.w700)),
                  Text(word, style: ts(19, color: color)),
                  if (meaning != null) Text(meaning, style: ts(14, w: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final heard = m.heard;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (heard != null)
          _word(m.passed ? 'Good, but it could be taken for' : 'It sounded like', heard, m.heardMeaning ?? 'Not a Portuguese word we know', m.passed ? C.yellowD : C.redD)
        else
          Padding(padding: const EdgeInsets.all(4), child: Text("I didn't hear this word", style: ts(13, color: C.sub, w: FontWeight.w700))),
        _word('You want to say', m.expected, m.meaning, C.greenD),
        for (final tip in m.tips)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppIcon(Ic.bulb, size: 22),
              const SizedBox(width: 10),
              Expanded(child: Text(tip, style: ts(14, w: FontWeight.w600))),
            ]),
          ),
      ]),
    );
  }
}

class _Speak extends StatefulWidget {
  final _Ctx c;
  final VoidCallback? onCantSpeak, onUnavailable;
  const _Speak({required this.c, this.onCantSpeak, this.onUnavailable});
  @override
  State<_Speak> createState() => _SpeakState();
}

class _SpeakState extends State<_Speak> with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  bool listening = false, ready = false;
  String heard = '';
  String? miss; // why the last try heard nothing
  AudioPlayer? player;
  final feedbackKey = GlobalKey();
  _Ctx get c => widget.c;

  @override
  void initState() {
    super.initState();
    Meanings.load();
    SpeechInput.ensure().then((ok) {
      if (!mounted) return;
      if (!ok) {
        widget.onUnavailable?.call();
        return;
      }
      setState(() => ready = true);
      SpeechInput.warm();
    });
  }

  @override
  void dispose() {
    pulse.dispose();
    player?.dispose();
    SpeechInput.cancel();
    super.dispose();
  }

  Future<void> mic() async {
    if (!ready || c.locked || SpeechInput.status.value != null) return;
    if (listening) {
      await SpeechInput.stop(); // _stopped() runs via onEnd
      return;
    }
    Sfx.tap();
    Speech.stop(); // don't let TTS bleed into the mic
    player?.stop();
    setState(() {
      listening = true;
      heard = '';
      miss = null;
    });
    pulse.repeat(reverse: true);
    await SpeechInput.listen((words, done) {
      if (!mounted) return;
      setState(() => heard = words);
      if (words.trim().isNotEmpty) c.onAnswer(words);
    }, enough: (words) => words.isNotEmpty && speechWords(words, c.ex.answers).every((w) => w.$2), onEnd: _stopped);
  }

  /// The recognizer finished, gave up or failed: back to "tap to try again", saying why if nothing was heard.
  void _stopped(String? error) {
    if (!mounted) return;
    pulse.stop();
    setState(() {
      listening = false;
      if (heard.trim().isNotEmpty) {
        speechMatches(heard, c.ex.answers) ? Sfx.correct() : Sfx.wrong();
        // bring the word-by-word result into sight on small screens
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = feedbackKey.currentContext;
          if (ctx != null && ctx.mounted) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 250), alignment: 0);
        });
      } else {
        miss = switch (error) {
          'error_no_match' || 'error_speech_timeout' || null when SpeechInput.noisy => "It's loud here. Hold the phone closer and tap the mic to try again.",
          'error_no_match' || 'error_speech_timeout' || null => "I didn't catch that. Tap the mic and speak a little louder.",
          'error_download' => "The speech model isn't ready. Check your connection and free space, then tap again.",
          'error_retry_ready' => 'Speech model ready. Tap the mic and say it.',
          'error_silent_mic' => "Your microphone sends only silence. Check that it isn't muted (on an emulator, turn on host audio input).",
          'error_engine' => "Couldn't check that. Tap the mic to try again.",
          'error_permission' => 'Allow the microphone for Portulingo in your settings.',
          _ => 'The microphone is busy. Tap to try again.',
        };
      }
    });
  }

  Widget _feedback() {
    final words = speechWords(heard, c.ex.answers);
    final hit = words.where((w) => w.$2).length;
    final pct = words.isEmpty ? 0 : hit * 100 ~/ words.length;
    final good = speechMatches(heard, c.ex.answers);
    final clip = SpeechInput.recording;
    return Container(
      key: feedbackKey,
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: _box(),
      child: Column(children: [
        Text(pct == 100 ? 'Excelente! $pct%' : good ? 'Muito bem! $pct%' : 'Not quite: $pct%', style: ts(20, color: good ? C.greenD : C.redD)),
        const SizedBox(height: 8),
        Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
          for (final (word, ok) in words)
            ActionChip(
              avatar: Icon(ok ? Icons.check_rounded : Icons.volume_up_rounded, size: 18, color: ok ? C.greenD : C.redD),
              label: Text(word, style: ts(16, color: ok ? C.greenD : C.redD)),
              backgroundColor: ok ? C.greenL : C.redL,
              onPressed: () => Speech.speak(word, slow: !ok),
            ),
        ]),
        if (pct < 100) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Tap a red word to hear it slowly.', style: ts(13, color: C.sub, w: FontWeight.w700))),
        const SizedBox(height: 8),
        Text('I heard: “${clearestHearing(heard, c.ex.answers)}”', textAlign: TextAlign.center, style: ts(15, w: FontWeight.w700)),
        if (clip != null)
          TextButton.icon(
            icon: const Icon(Icons.hearing_rounded),
            label: Text('HEAR YOURSELF', style: ts(14, color: C.blue)),
            onPressed: () {
              Speech.stop();
              (player ??= AudioPlayer()).play(BytesSource(clip, mimeType: 'audio/wav'));
            },
          ),
        for (final m in explainMistakes(heard, c.ex.answers).take(3)) _MistakeCard(m),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ex = c.ex;
    return SingleChildScrollView(
      child: Column(children: [
        Align(alignment: Alignment.centerLeft, child: c.head),
        Talker(
          cast: castFor(ex.key),
          size: c.charSize,
          verdict: c.verdict,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              SpeakerButton(ex.speak!),
              const SizedBox(width: 10),
              Flexible(child: HintText(ex.sentence!, style: ts(20, color: bubbleInk, w: FontWeight.w800), enabled: c.hints)),
            ]),
            if (ex.gloss != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(ex.gloss!, style: ts(14, color: const Color(0xFF7A8AA6), w: FontWeight.w600))),
          ]),
        ),
        const SizedBox(height: 22),
        AnimatedBuilder(
          animation: pulse,
          builder: (_, child) => Transform.scale(scale: 1 + .08 * pulse.value, child: child),
          child: Chunky(
            circle: true,
            width: 84,
            height: 84,
            padding: EdgeInsets.zero,
            color: listening ? C.red : (ready ? C.blue : C.locked),
            edge: listening ? C.redD : (ready ? C.blueD : C.line),
            onTap: ready && !c.locked ? mic : null,
            child: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 42),
          ),
        ),
        const SizedBox(height: 10),
        // Moves with your voice, so you can see the mic is picking you up.
        if (listening)
          ValueListenableBuilder<double>(
            valueListenable: SpeechInput.level,
            builder: (_, v, _) => SpeechInput.status.value != null ? const SizedBox() : SizedBox(width: 160, child: LinearProgressIndicator(value: v, minHeight: 8, borderRadius: BorderRadius.circular(4), color: C.green, backgroundColor: C.line)),
          ),
        ValueListenableBuilder<String?>(
          valueListenable: SpeechInput.status,
          builder: (_, status, _) => Text(
            status ?? (!ready ? 'Checking the microphone…' : listening ? 'Listening… tap to stop' : heard.isEmpty ? 'Tap the mic and say it' : 'Tap the mic to try again'),
            textAlign: TextAlign.center,
            style: ts(14, color: C.sub, w: FontWeight.w700),
          ),
        ),
        if (miss != null && !listening)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(miss!, textAlign: TextAlign.center, style: ts(14, color: miss!.startsWith('Speech model ready') ? C.greenD : C.red, w: FontWeight.w700))),
        if (heard.isNotEmpty) _feedback(),
        if (!c.locked) TextButton(onPressed: widget.onCantSpeak, child: Text("CAN'T SPEAK NOW", style: ts(14, color: C.sub))),
      ]),
    );
  }
}
