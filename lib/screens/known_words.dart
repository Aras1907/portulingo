import 'package:flutter/material.dart';
import '../models.dart';
import '../sfx.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../tts.dart';
import '../widgets/picture.dart';

/// "Já sei": tap the words of a unit you already know; lessons then skip their intros and repeats.
/// Pops with true when every word of the unit ended up known.
class KnownWordsScreen extends StatefulWidget {
  final Unit unit;
  final int unitIndex;
  const KnownWordsScreen({super.key, required this.unit, required this.unitIndex});
  @override
  State<KnownWordsScreen> createState() => _KnownWordsScreenState();
}

class _KnownWordsScreenState extends State<KnownWordsScreen> {
  late final List<Vocab> words = () {
    final seen = <String>{};
    return [for (final l in widget.unit.lessons) for (final v in l.vocab) if (seen.add(v.pt)) v];
  }();
  late final Set<String> sel = {for (final v in words) if (app.isKnown(v.pt)) v.pt};

  bool get all => words.isNotEmpty && sel.length == words.length;

  void toggle(String pt) {
    Sfx.tap();
    setState(() => sel.contains(pt) ? sel.remove(pt) : sel.add(pt));
  }

  void confirm() {
    final keys = [for (final v in words) v.pt];
    app.unmarkKnown(keys.where((k) => !sel.contains(k)));
    app.markKnown(sel);
    Navigator.pop(context, all);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.unit;
    return Scaffold(
      appBar: AppBar(title: Text('Já sei · ${u.title}', style: ts(20)), backgroundColor: C.bg, elevation: 0),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Row(children: [
                  Expanded(child: Text('Tap the words you already know. Lessons will skip them.', style: ts(15, color: C.sub, w: FontWeight.w700))),
                  TextButton(
                    onPressed: () => setState(() {
                      if (all) {
                        sel.clear();
                      } else {
                        sel.addAll(words.map((v) => v.pt));
                      }
                    }),
                    child: Text(all ? 'CLEAR' : 'SELECT ALL', style: ts(14, color: C.blue)),
                  ),
                ]),
              ),
              Expanded(
                child: words.isEmpty
                    ? Center(child: Text('Nothing to skip here.', style: ts(16, color: C.sub)))
                    : ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                        Wrap(spacing: 10, runSpacing: 10, children: [for (final v in words) _tile(v)]),
                        const SizedBox(height: 16),
                      ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: BigButton(sel.isEmpty ? 'DONE' : 'SKIP THESE (${sel.length})', onTap: confirm),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _tile(Vocab v) {
    final on = sel.contains(v.pt);
    return Chunky(
      color: on ? C.greenL : C.bg,
      edge: on ? C.green : C.line,
      border: on ? C.green : C.line,
      depth: 3,
      radius: 14,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      onTap: () => toggle(v.pt),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (v.emoji != null) Picture(v.emoji!, size: 22),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(v.pt, style: ts(16, color: on ? C.greenD : C.text)),
          Text(v.en.first, style: ts(12, color: C.sub, w: FontWeight.w700)),
        ]),
        IconButton(visualDensity: VisualDensity.compact, onPressed: () => Speech.speak(v.pt), icon: Icon(Icons.volume_up_rounded, size: 20, color: C.blue)),
        Icon(on ? Icons.check_circle_rounded : Icons.circle_outlined, size: 20, color: on ? C.green : C.line),
        const SizedBox(width: 6),
      ]),
    );
  }
}
