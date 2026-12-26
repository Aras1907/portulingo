import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../characters/characters.dart';
import '../data/course.dart';
import '../state/account.dart';
import '../state/app_state.dart';
import '../state/notifier.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/icons.dart';
import '../widgets/mascot_slot.dart';
import 'auth.dart';

const _reasons = [('✈️', 'Travel'), ('👨‍👩‍👧', 'Family and friends'), ('🎭', 'Culture'), ('💼', 'Work'), ('🧠', 'Brain training'), ('✨', 'Other')];
const _levels = [('🌱', 'New to Portuguese', 0), ('🔤', 'I know some words', 1), ('💬', 'I can have basic conversations', 3), ('🎓', 'I am intermediate', 5)];
const _goals = [(10, 'Casual', '5 min a day'), (20, 'Regular', '10 min a day'), (30, 'Serious', '15 min a day'), (50, 'Intense', '25 min a day')];

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  // steps: 0 welcome, 1 reason, 2 level, 3 placement offer, 4 goal, 5 reminder, 6 optional account
  int step = 0, prev = 0, skipUnits = 0, goal = 20, minutes = 19 * 60;
  String reason = '';
  int level = -1;
  bool testing = false;
  static const total = 7;

  bool get needsPlacement => level > 0;

  void go(int to) => setState(() {
        prev = step;
        step = to;
        testing = false;
      });

  void next() => go(step == 2 && !needsPlacement ? 4 : step + 1);
  void back() => go(step == 4 && !needsPlacement ? 2 : (step == 6 && kIsWeb ? 4 : step - 1));

  Future<void> finish({required bool remind}) async {
    var on = remind;
    if (remind) on = await Notifier.requestPermission();
    if (skipUnits > 0) app.placeAhead(skipUnits);
    app.update(() {
      app.reason = reason;
      app.level = level < 0 ? '' : _levels[level].$2;
      app.dailyGoal = goal;
      app.reminderOn = on;
      app.reminderMinutes = minutes;
    });
    if (account.signedIn) {
      app.completeOnboarding();
    } else if (mounted) {
      go(6);
    }
  }

  Future<void> _haveAccount() async {
    final ok = await Navigator.push<bool>(context, slideUp(const AuthScreen(signIn: true)));
    // Progress restored from the account: nothing left to set up.
    if (ok != true || !mounted) return;
    if (app.xp > 0 || app.completed.isNotEmpty) {
      app.completeOnboarding();
    } else {
      next(); // new account: carry on with the setup, away from the sign-in welcome page
    }
  }

  Widget _opt(String? e, String t, bool sel, VoidCallback tap, {String? sub}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Chunky.outline(
          fill: sel ? C.blueL : null,
          line: sel ? C.blue : C.line,
          edge: sel ? C.blueD : C.line,
          width: double.infinity,
          onTap: tap,
          child: Row(children: [
            e == null ? const AppIcon(Ic.target, size: 34) : Text(e, style: const TextStyle(fontSize: 30)),
            const SizedBox(width: 14),
            Expanded(child: Text(t, style: ts(17, color: sel ? C.blue : C.text))),
            if (sub != null) Flexible(child: Text(sub, overflow: TextOverflow.ellipsis, style: ts(12, color: C.sub))),
          ]),
        ),
      );

  Widget _page(String title, List<Widget> body, {required Widget button, MascotMood mood = MascotMood.happy}) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
        child: Column(children: [
          Row(children: [
            MascotSlot(mood: mood, size: 64),
            const SizedBox(width: 12),
            Expanded(child: SpeechBubble(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)))),
          ]),
          const SizedBox(height: 18),
          Expanded(child: ListView(children: body)),
          button,
        ]),
      );

  Widget _body() {
    switch (step) {
      case 0:
        return Padding(
          padding: const EdgeInsets.all(28),
          child: Column(children: [
            const Spacer(),
            const SpeechBubble(child: Text('Olá! Eu sou o Galo. Vamos aprender português!')),
            const MascotSlot(mood: MascotMood.cheer, size: 170),
            const SizedBox(height: 4),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final c in [Cast.lurdes, Cast.tiago, Cast.ines, Cast.manuel, Cast.rita, Cast.bolacha]) CharacterView(c, mood: Mood.happy, size: 54),
            ]),
            const SizedBox(height: 8),
            Text('Portulingo', style: ts(40, color: C.blue)),
            const SizedBox(height: 8),
            Text('Learn European Portuguese in small, fun steps.', textAlign: TextAlign.center, style: ts(18, color: C.sub, w: FontWeight.w700)),
            const Spacer(),
            BigButton('GET STARTED', onTap: next),
            if (!account.signedIn) TextButton(onPressed: _haveAccount, child: Text('I ALREADY HAVE AN ACCOUNT', style: ts(14, color: C.blue))),
          ]),
        );
      case 1:
        return _page('Olá! Why are you learning Portuguese?', [
          for (final r in _reasons) _opt(r.$1, r.$2, reason == r.$2, () => setState(() => reason = r.$2)),
        ], button: BigButton('CONTINUE', onTap: reason.isEmpty ? null : next));
      case 2:
        return _page('How much Portuguese do you know?', [
          for (var i = 0; i < _levels.length; i++) _opt(_levels[i].$1, _levels[i].$2, level == i, () => setState(() => level = i)),
        ], button: BigButton('CONTINUE', onTap: level < 0 ? null : next));
      case 3:
        final n = min(_levels[level].$3, units.length - 1);
        if (testing) return _Placement(maxUnits: n, onDone: (passed) { skipUnits = passed; go(4); });
        return _page('Want to skip what you already know?', [
          Text('Take a quick placement test and we will unlock the units you already know. You can also start from the beginning.', style: ts(16, color: C.sub, w: FontWeight.w700, h: 1.4)),
        ], button: Column(children: [
          BigButton('TAKE PLACEMENT TEST', onTap: () => setState(() => testing = true)),
          const SizedBox(height: 4),
          TextButton(onPressed: () { skipUnits = 0; go(4); }, child: Text('START FROM THE BEGINNING', style: ts(15, color: C.blue))),
        ]), mood: MascotMood.thinking);
      case 4:
        return _page('Pick a daily goal', [
          for (final g in _goals) _opt(null, g.$2, goal == g.$1, () => setState(() => goal = g.$1), sub: '${g.$1} XP · ${g.$3}'),
        ], button: BigButton('CONTINUE', onTap: kIsWeb ? () => finish(remind: false) : next)); // no scheduled reminders in a browser
      case 6:
        return _page('Last step! Save your progress?', [
          Text('Create a free account to keep your progress safe, switch phones and join the weekly leagues. You can do this later from your profile.', style: ts(16, color: C.sub, w: FontWeight.w700, h: 1.4)),
        ], button: Column(children: [
          BigButton('CREATE FREE ACCOUNT', onTap: () async {
            final ok = await Navigator.push<bool>(context, slideUp(const AuthScreen()));
            if (ok == true) app.completeOnboarding();
          }),
          const SizedBox(height: 10),
          SocialButtons(onSignedIn: app.completeOnboarding),
          TextButton(onPressed: app.completeOnboarding, child: Text('SKIP FOR NOW', style: ts(15, color: C.sub))),
        ]), mood: MascotMood.cheer);
      default:
        final t = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
        return _page('When should I remind you to practise? Tudo pronto!', [
          Chunky.outline(
            width: double.infinity,
            onTap: () async {
              final r = await showTimePicker(context: context, initialTime: t);
              if (r != null) setState(() => minutes = r.hour * 60 + r.minute);
            },
            child: Row(children: [
              const Text('⏰', style: TextStyle(fontSize: 30)),
              const SizedBox(width: 14),
              Expanded(child: Text('Every day at', style: ts(17))),
              Text(t.format(context), style: ts(22, color: C.blue)),
            ]),
          ),
        ], button: Column(children: [
          BigButton('ALLOW REMINDERS AND START', onTap: () => finish(remind: true)),
          TextButton(onPressed: () => finish(remind: false), child: Text('NOT NOW', style: ts(15, color: C.sub))),
        ]), mood: MascotMood.cheer);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: step == 0,
        onPopInvokedWithResult: (didPop, _) => didPop ? null : back(),
        child: Scaffold(
          body: SafeArea(
            child: Column(children: [
              if (step > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 24, 0),
                  child: Row(children: [
                    IconButton(onPressed: back, icon: Icon(Icons.arrow_back_rounded, color: C.sub, size: 28)),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: step / (total - 1)),
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOutCubic,
                          builder: (_, p, _) => LinearProgressIndicator(value: p, minHeight: 14, backgroundColor: C.locked, color: C.green),
                        ),
                      ),
                    ),
                  ]),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, a) {
                    final fwd = step >= prev;
                    return FadeTransition(
                      opacity: a,
                      child: SlideTransition(position: Tween(begin: Offset(fwd ? .3 : -.3, 0), end: Offset.zero).animate(a), child: child),
                    );
                  },
                  child: KeyedSubtree(key: ValueKey('$step$testing'), child: _body()),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Short vocabulary test: two questions per unit, stops at the first unit with a miss.
class _Placement extends StatefulWidget {
  final int maxUnits;
  final void Function(int passed) onDone;
  const _Placement({required this.maxUnits, required this.onDone});
  @override
  State<_Placement> createState() => _PlacementState();
}

class _PlacementState extends State<_Placement> {
  late final qs = _build();
  int i = 0, passed = 0;
  bool missed = false;
  String? picked;

  List<(int, String, String, List<String>)> _build() {
    final r = Random();
    final out = <(int, String, String, List<String>)>[];
    final all = [for (final l in allLessons) ...l.vocab];
    for (var u = 0; u < widget.maxUnits; u++) {
      final vs = [for (final l in units[u].lessons) ...l.vocab]..shuffle(r);
      for (final v in vs.take(2)) {
        final opts = <String>{v.en.first};
        while (opts.length < 4) {
          opts.add(all[r.nextInt(all.length)].en.first);
        }
        out.add((u, v.pt, v.en.first, opts.toList()..shuffle(r)));
      }
    }
    return out;
  }

  Future<void> _pick(String o) async {
    if (picked != null) return;
    final q = qs[i];
    setState(() => picked = o);
    if (o != q.$3) missed = true;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    final last = i + 1 >= qs.length, unitEnds = last || qs[i + 1].$1 != q.$1;
    if (missed) return widget.onDone(passed);
    if (unitEnds) passed = q.$1 + 1;
    if (last) return widget.onDone(passed);
    setState(() { i++; picked = null; });
  }

  @override
  Widget build(BuildContext context) {
    if (qs.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone(0));
      return const SizedBox();
    }
    final q = qs[i];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Placement test · ${i + 1}/${qs.length}', style: ts(14, color: C.sub)),
        const SizedBox(height: 20),
        Text('What does this mean?', style: ts(18, color: C.sub)),
        const SizedBox(height: 8),
        Text(q.$2, style: ts(34, color: C.blue)),
        const SizedBox(height: 24),
        for (final o in q.$4)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Chunky.outline(
              fill: picked == null ? null : o == q.$3 ? C.greenL : (o == picked ? C.redL : null),
              line: picked == null ? C.line : o == q.$3 ? C.green : (o == picked ? C.red : C.line),
              width: double.infinity,
              onTap: () => _pick(o),
              child: Text(o, style: ts(17)),
            ),
          ),
        const Spacer(),
        Center(child: TextButton(onPressed: () => widget.onDone(passed), child: Text("I DON'T KNOW", style: ts(14, color: C.sub)))),
      ]),
    );
  }
}
