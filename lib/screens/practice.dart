import 'package:flutter/material.dart';
import '../data/course.dart';
import '../logic/generator.dart';
import '../state/app_state.dart';
import '../tts.dart';
import '../models.dart';
import '../state/srs.dart' show Strength;
import '../widgets/icons.dart';
import 'sounds.dart';
import 'stories.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import 'lesson.dart';
import 'flashcards.dart';
import 'listen_type.dart';
import '../widgets/picture.dart';

const mistakesTitle = 'Mistakes';

void _go(BuildContext context, List<String> keys, String title) {
  final ls = allLessons.where((l) => app.isDone(l.id));
  final v = [for (final l in ls) ...l.vocab], s = [for (final l in ls) ...l.sentences];
  Navigator.push(context, slideUp(LessonScreen(exercises: generatePractice(keys, v, s), lessonId: null, title: title)));
}

void _session(BuildContext context, List<Exercise> ex, String title) =>
    Navigator.push(context, slideUp(LessonScreen(exercises: ex, lessonId: null, title: title)));

/// The daily review: due words from every topic, mixed. Also works early, with the weakest words.
void startReview(BuildContext context) {
  final words = [for (final k in app.reviewWords(early: true)) app.deck[k]!];
  if (words.isEmpty) return toast(context, 'Finish a lesson first');
  final sentences = [for (final l in allLessons) if (app.isDone(l.id)) ...l.sentences];
  final ex = generateReview(words, app.deck.values.toList(), sentences, stability: (v) => app.srs[v.pt]?.stability ?? 0, listening: app.listeningEnabled);
  Navigator.push(context, slideUp(LessonScreen(exercises: ex, lessonId: null, title: 'Daily review', review: true)));
}

/// Random review session (used by the "practice" shortcut).
void startPractice(BuildContext context) {
  if (!allLessons.any((l) => app.isDone(l.id))) return toast(context, 'Finish a lesson first');
  _go(context, const [], 'Review');
}

class PracticePage extends StatelessWidget {
  const PracticePage({super.key});

  Widget _card(Ic icon, String title, String sub, Color c, Color d, VoidCallback? onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Chunky(
          color: onTap == null ? C.locked : c,
          edge: onTap == null ? C.lineD : d,
          onTap: onTap,
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            IconTile(icon, size: 52, dim: onTap == null),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: ts(20, color: onTap == null ? C.sub : Colors.white)),
                Text(sub, style: ts(14, color: onTap == null ? C.sub : Colors.white70, w: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          final any = allLessons.any((l) => app.isDone(l.id));
          final n = app.mistakes.length, ready = app.reviewWords().length;
          const first = 'Finish a lesson first';
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text('Practice', style: ts(30)),
            const SizedBox(height: 14),
            if (any) const MemoryCard(),
            _card(Ic.brain, 'Daily review', !any ? first : ready == 0 ? 'Nothing due. Review early if you like' : ready == 1 ? '1 word ready, mixed from all topics' : app.dueCount > ready ? '${app.dueCount} words due, $ready at a time' : '$ready words ready, mixed from all topics',
                C.green, C.greenD, any ? () => startReview(context) : null),
            _card(Ic.target, 'Review mistakes', n == 0 ? 'No mistakes to review' : n == 1 ? '1 item to strengthen' : '$n items to strengthen', C.red, C.redD,
                n == 0 || !any ? null : () => _go(context, app.mistakes.take(9).toList(), mistakesTitle)),
            _card(Ic.cards, 'Cartões', !any ? first : ready == 0 ? 'All caught up. Come back tomorrow' : ready == 1 ? '1 card ready, swipe or type' : '$ready cards ready, swipe or type', C.yellowD, _amberD,
                any ? () => Navigator.push(context, slideUp(const FlashcardsScreen())) : null),
            if (app.speakingEnabled)
              _card(Ic.mic, 'Speaking practice', any ? 'Say it out loud' : first, C.red, C.redD,
                  any ? () => _session(context, generateSpeakingPractice(), 'Speaking') : null),
            _card(Ic.headphones, 'Listening practice', any ? 'Train your ear' : first, C.blue, C.blueD,
                any ? () => _session(context, generateListeningPractice(), 'Listening') : null),
            _card(Ic.story, 'Histórias', 'Short stories with your favourite characters', C.yellowD, _amberD,
                () => Navigator.push(context, slideUp(const StoriesScreen()))),
            _card(Ic.review, 'Ouvir e Escrever', 'Dictation, spelling and comprehension', C.green, C.greenD,
                () => Navigator.push(context, slideUp(const ListenTypeScreen()))),
            _card(Ic.sound, 'Sons', 'Pronunciation guide and sound quiz', C.blueD, const Color(0xFF0F3C7A),
                () => Navigator.push(context, slideUp(const SoundsScreen()))),
            _card(Ic.books, 'Words learned', any ? '${app.wordsLearned} words, tap to hear them' : first, C.green, C.greenD,
                any ? () => Navigator.push(context, slideUp(const WordsScreen())) : null),
            _card(Ic.shuffle, 'Random review', any ? 'Mix of everything you learned' : first, C.blue, C.blueD,
                any ? () => _go(context, const [], 'Review') : null),
          ]);
        },
      );
}

const _amberD = Color(0xFFA9760A);

/// One green ramp, from words still taking root to words that last. Same order everywhere.
Color strengthColor(Strength s) => switch (s) {
      Strength.fresh => C.locked,
      Strength.growing => C.dark ? const Color(0xFF1F7A4B) : const Color(0xFF5FBF8C),
      Strength.familiar => C.dark ? const Color(0xFF35B872) : const Color(0xFF259158),
      Strength.strong => C.dark ? const Color(0xFFA5EBC5) : const Color(0xFF0B5A31),
    };
const strengthNames = {Strength.strong: 'Strong', Strength.familiar: 'Familiar', Strength.growing: 'Growing', Strength.fresh: 'Not practised'};

/// What is really in memory: progress that XP alone does not show.
class MemoryCard extends StatelessWidget {
  const MemoryCard({super.key});
  @override
  Widget build(BuildContext context) {
    final counts = {for (final s in strengthNames.keys) s: app.strengthCount(s)}..removeWhere((_, n) => n == 0);
    final m = app.memoryNow;
    if (counts.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Your memory', style: ts(18)),
        if (m != null) Text('You probably still know about ${(m * 100).round()}% of the words you have practised.', style: ts(14, color: C.sub, w: FontWeight.w700)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 14,
            child: Row(spacing: 2, children: [
              for (final e in counts.entries) Expanded(flex: e.value, child: ColoredBox(color: strengthColor(e.key), child: const SizedBox.expand())),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 16, runSpacing: 6, children: [
          for (final e in counts.entries)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 11, height: 11, decoration: BoxDecoration(color: strengthColor(e.key), borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 6),
              Text('${e.value} ', style: ts(14)),
              Text(strengthNames[e.key]!, style: ts(13, color: C.sub, w: FontWeight.w700)),
            ]),
        ]),
      ]),
    );
  }
}

class WordsScreen extends StatefulWidget {
  const WordsScreen({super.key});
  @override
  State<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends State<WordsScreen> {
  String q = '';

  Widget _strength(Strength s) => Tooltip(
        message: strengthNames[s]!,
        child: Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: [
          for (var i = 1; i <= 3; i++)
            Container(width: 6, height: 6.0 + i * 4, decoration: BoxDecoration(color: i <= s.index ? strengthColor(s) : C.locked, borderRadius: BorderRadius.circular(2))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final all = [for (final l in allLessons) if (app.isDone(l.id)) for (final v in l.vocab) if (seen.add(v.pt)) v];
    final s = q.trim().toLowerCase();
    final list = [for (final v in all) if (s.isEmpty || v.pt.toLowerCase().contains(s) || v.en.any((e) => e.toLowerCase().contains(s))) v];
    return Scaffold(
      appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Palavras (${all.length})', style: ts(22))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search', border: OutlineInputBorder()),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text('No words found', style: ts(16, color: C.sub)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final v = list[i];
                    return ListTile(
                      leading: SizedBox(width: 48, child: v.emoji == null ? null : Center(child: Picture(v.emoji!, size: 28))),
                      title: Text(v.pt, style: ts(18)),
                      subtitle: Text(v.en.first, style: ts(14, color: C.sub, w: FontWeight.w700)),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (app.srs[v.pt]?.strength case final g?) _strength(g),
                        IconButton(icon: const Icon(Icons.volume_up_rounded, color: C.blue), onPressed: () => Speech.speak(v.pt)),
                      ]),
                      onTap: () => Speech.speak(v.pt),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
