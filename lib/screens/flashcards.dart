import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/course.dart';
import '../logic/checker.dart';
import '../models.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../state/srs.dart';
import '../theme.dart';
import '../tts.dart';
import '../widgets/chunky.dart';
import '../widgets/exercise_views.dart' show SpeakerButton, accentKeys;
import 'complete.dart';

enum CardMode { swipe, type }

/// Every word from completed lessons, once each, keyed by `pt`.
Map<String, Vocab> flashcardDeck() => {
  for (final l in allLessons)
    if (app.isDone(l.id))
      for (final v in l.vocab) v.pt: v,
};

/// Words due for review right now (for the Practice card).
/// Cards ready now: due ones plus today's new ones (what the next session would show).
Future<int> flashcardsDue() async => srsPick(flashcardDeck().keys.toList(), await srsLoad(), DateTime.now()).length;

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});
  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  Map<String, SrsCard>? sched;

  @override
  void initState() {
    super.initState();
    srsLoad().then((s) => mounted ? setState(() => sched = s) : null);
  }

  void _start(CardMode m, Map<String, Vocab> deck, Map<String, SrsCard> s) {
    Sfx.tap();
    final keys = srsPick(deck.keys.toList(), s, DateTime.now())..shuffle();
    if (keys.isEmpty) return;
    Navigator.pushReplacement(context, slideUp(_Session(mode: m, deck: deck, sched: s, keys: keys)));
  }

  Widget _mode(String emoji, String title, String sub, Color c, Color d, VoidCallback? onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Chunky(
      color: onTap == null ? C.locked : c,
      edge: onTap == null ? C.lineD : d,
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 36)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ts(20, color: Colors.white)),
                Text(
                  sub,
                  style: ts(14, color: Colors.white70, w: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final deck = flashcardDeck(), s = sched;
    final ready = s != null && deck.isNotEmpty;
    final picked = ready ? srsPick(deck.keys.toList(), s, DateTime.now()) : <String>[];
    final due = ready ? srsDueCount(deck.keys, s, DateTime.now()) : 0;
    final ok = picked.isNotEmpty;
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        scrolledUnderElevation: 0,
        title: Text('Cartões', style: ts(22)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                !ready
                    ? 'Finish a lesson to unlock cards.'
                    : ok
                    ? '$due due, ${picked.length - due} new today'
                    : 'All caught up! Come back later.',
                style: ts(16, color: C.sub, w: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _mode(
                '👆',
                'Deslizar',
                'Flip the card, swipe right if you knew it',
                C.green,
                C.greenD,
                ok && s != null ? () => _start(CardMode.swipe, deck, s) : null,
              ),
              _mode('⌨️', 'Escrever', 'Advanced: type the answer from memory', C.blue, C.blueD, ok && s != null ? () => _start(CardMode.type, deck, s) : null),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: C.yellowL, borderRadius: BorderRadius.circular(16)),
                child: Text(
                  'Tip: spaced repetition shows each word just before you forget it. Recall it actively, in both directions, '
                  'and missed cards come back in the same session.',
                  style: ts(14, color: C.text, w: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Session extends StatefulWidget {
  final CardMode mode;
  final Map<String, Vocab> deck;
  final Map<String, SrsCard> sched;
  final List<String> keys;
  const _Session({required this.mode, required this.deck, required this.sched, required this.keys});
  @override
  State<_Session> createState() => _SessionState();
}

class _SessionState extends State<_Session> with SingleTickerProviderStateMixin {
  late final q = SrsQueue(widget.keys);
  late final sched = {...widget.sched};
  late final ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
  final start = DateTime.now(), rng = Random();
  final input = TextEditingController(), focus = FocusNode();
  int combo = 0, maxCombo = 0, firstRight = 0, cardNo = 0;
  double dx = 0, _from = 0, _to = 0;
  bool flipped = false, busy = false, enToPt = true;
  Verdict? verdict; // type mode: set after checking

  Vocab? get card => q.current == null ? null : widget.deck[q.current];

  @override
  void initState() {
    super.initState();
    ctl.addListener(() => setState(() => dx = _from + (_to - _from) * Curves.easeOut.transform(ctl.value)));
    _pickDirection();
  }

  @override
  void dispose() {
    ctl.dispose();
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  void _pickDirection() => enToPt = (sched[q.current]?.box ?? 0) < 2 || rng.nextInt(3) != 0;

  void _fling(bool right, double w) {
    if (busy) return;
    busy = true;
    _from = dx;
    _to = (right ? 1 : -1) * w * 1.4;
    ctl.forward(from: 0).then((_) => _advance(right));
  }

  void _snapBack() {
    _from = dx;
    _to = 0;
    ctl.forward(from: 0);
  }

  void _advance(bool right) {
    if (!mounted) return;
    final k = q.current;
    if (k == null) return;
    final first = q.answer(right);
    if (first) {
      sched[k] = srsGrade(sched[k], right, DateTime.now());
      srsSave(sched);
      if (right) firstRight++;
    }
    combo = right ? combo + 1 : 0;
    maxCombo = max(maxCombo, combo);
    right ? Sfx.correct() : Sfx.wrong();
    setState(() {
      dx = 0;
      flipped = false;
      busy = false;
      verdict = null;
      cardNo++;
      input.clear();
      _pickDirection();
    });
    if (q.done) return _finish();
    if (widget.mode == CardMode.type) focus.requestFocus();
  }

  void _finish() {
    final res = app.finish(null, firstRight, q.total, DateTime.now().difference(start).inSeconds, maxCombo: maxCombo);
    Navigator.pushReplacement(context, slideUp(CompleteScreen(result: res, headline: 'Cartões completos!')));
  }

  void _check() {
    final v = card;
    if (v == null || verdict != null || input.text.trim().isEmpty) return;
    final r = checkAnswer(input.text, enToPt ? [v.pt] : v.en);
    setState(() => verdict = r);
    r == Verdict.wrong ? Sfx.wrong() : Sfx.correct();
    Speech.speak(v.pt);
  }

  void _insert(String ch) {
    final sel = input.selection, t = input.text;
    final a = sel.isValid ? sel.start : t.length, z = sel.isValid ? sel.end : t.length;
    input.value = TextEditingValue(
      text: t.replaceRange(a, z, ch),
      selection: TextSelection.collapsed(offset: a + ch.length),
    );
    focus.requestFocus();
  }

  Widget _face(Vocab v, bool back, {double tint = 0}) {
    final border = tint > 0
        ? C.green
        : tint < 0
        ? C.red
        : C.line;
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color.lerp(C.card, tint > 0 ? C.greenL : C.redL, tint.abs().clamp(0, 1)),
        border: Border.all(color: border, width: 3),
        borderRadius: BorderRadius.circular(24),
      ),
      child: back
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(v.emoji ?? '💬', style: const TextStyle(fontSize: 64)),
                const SizedBox(height: 10),
                Text(v.en.first, textAlign: TextAlign.center, style: ts(30)),
                const SizedBox(height: 6),
                Text(
                  v.pt,
                  style: ts(18, color: C.sub, w: FontWeight.w800),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(v.pt, textAlign: TextAlign.center, style: ts(36)),
                const SizedBox(height: 16),
                SpeakerButton(v.pt),
                const SizedBox(height: 16),
                Text(
                  'Tap to flip',
                  style: ts(13, color: C.sub, w: FontWeight.w800),
                ),
              ],
            ),
    );
  }

  Widget _swipe(Vocab v) => LayoutBuilder(
    builder: (_, box) {
      final w = box.maxWidth, p = (dx / (w * .35)).clamp(-1.0, 1.0);
      final next = q.left > 1 ? widget.deck[q.second] : null;
      return Column(
        children: [
          Expanded(
            child: Center(
              // A card-shaped card (not the whole screen), with the next one peeking out below it.
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 440),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (next != null)
                      Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(0, 18 * (1 - p.abs())),
                          child: Transform.scale(
                            scale: .92 + .08 * p.abs(),
                            child: Opacity(opacity: .7, child: _face(next, false)),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: busy
                            ? null
                            : () => setState(() {
                                flipped = !flipped;
                                Sfx.tap();
                              }),
                        onPanUpdate: busy
                            ? null
                            : (d) {
                                ctl.stop();
                                setState(() => dx += d.delta.dx);
                              },
                        onPanEnd: (d) {
                          if (busy) return;
                          final vx = d.velocity.pixelsPerSecond.dx;
                          if (dx.abs() > w * .3 || vx.abs() > 900) {
                            _fling(vx.abs() > 900 ? vx > 0 : dx > 0, w);
                          } else {
                            _snapBack();
                          }
                        },
                        child: Transform.translate(
                          offset: Offset(dx, 0),
                          child: Transform.rotate(
                            angle: p * .25,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 160),
                              child: KeyedSubtree(
                                key: ValueKey('$cardNo$flipped'),
                                child: _face(v, flipped, tint: p),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Chunky(
                  color: C.red,
                  edge: C.redD,
                  onTap: busy ? null : () => _fling(false, w),
                  child: Center(
                    child: Text('✗  Ainda não', style: ts(17, color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Chunky(
                  color: C.green,
                  edge: C.greenD,
                  onTap: busy ? null : () => _fling(true, w),
                  child: Center(
                    child: Text('Sei  ✓', style: ts(17, color: Colors.white)),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );

  Widget _type(Vocab v) {
    final r = verdict, shown = r != null, right = r != null && r != Verdict.wrong;
    OutlineInputBorder b(Color col) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: col, width: 2),
    );
    final msg = r == null
        ? ''
        : r == Verdict.correct
        ? 'Certo!'
        : r == Verdict.wrong
        ? 'Not quite'
        : r == Verdict.accentsOff
        ? 'Check the accents'
        : 'Almost, small typo';
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: C.card,
              border: Border.all(color: C.line, width: 3),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Text(
                  enToPt ? 'Type in Portuguese' : 'Type in English',
                  style: ts(13, color: C.sub, w: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (enToPt) ...[
                  Text(v.emoji ?? '💬', style: const TextStyle(fontSize: 56)),
                  Text(v.en.first, textAlign: TextAlign.center, style: ts(28)),
                ] else ...[
                  Text(v.pt, textAlign: TextAlign.center, style: ts(32)),
                  const SizedBox(height: 10),
                  SpeakerButton(v.pt),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: input,
            focusNode: focus,
            enabled: !shown,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            style: ts(20, w: FontWeight.w700),
            decoration: InputDecoration(
              hintText: enToPt ? 'Escreve em português' : 'Write in English',
              hintStyle: ts(18, color: C.lineD, w: FontWeight.w600),
              filled: true,
              fillColor: C.card,
              border: b(C.line),
              enabledBorder: b(C.line),
              focusedBorder: b(C.blue),
              disabledBorder: b(right ? C.green : C.red),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => shown ? _advance(right) : _check(),
          ),
          if (enToPt && !shown)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final ch in accentKeys)
                    Material(
                      color: C.blueL,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _insert(ch),
                        child: SizedBox(
                          width: 38,
                          height: 40,
                          child: Center(
                            child: Text(ch, style: ts(20, color: C.blue)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (shown)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: right ? C.greenL : C.redL, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(msg, style: ts(18, color: right ? C.greenD : C.redD)),
                  if (r != Verdict.correct) Text(enToPt ? v.pt : v.en.first, style: ts(20, color: C.text)),
                ],
              ),
            ),
          const SizedBox(height: 14),
          BigButton(
            shown ? 'Continuar' : 'Verificar',
            color: shown && !right ? C.red : C.green,
            edge: shown && !right ? C.redD : C.greenD,
            onTap: shown ? () => _advance(right) : (input.text.trim().isEmpty ? null : _check),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = card;
    final done = q.total - q.left;
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        scrolledUnderElevation: 0,
        title: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: q.total == 0 ? 0 : (done / q.total).clamp(0.0, 1.0), minHeight: 14, color: C.green, backgroundColor: C.line),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(combo >= 2 ? '🔥 x$combo' : '', style: ts(18, color: C.yellowD)),
            ),
          ),
        ],
      ),
      body: v == null
          ? const SizedBox()
          : CallbackShortcuts(
              bindings: widget.mode == CardMode.swipe
                  ? {
                      const SingleActivator(LogicalKeyboardKey.arrowRight): () => _fling(true, 400),
                      const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _fling(false, 400),
                      const SingleActivator(LogicalKeyboardKey.space): () => setState(() => flipped = !flipped),
                    }
                  : const {},
              child: Focus(
                autofocus: widget.mode == CardMode.swipe,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(padding: const EdgeInsets.all(20), child: widget.mode == CardMode.swipe ? _swipe(v) : _type(v)),
                  ),
                ),
              ),
            ),
    );
  }
}
