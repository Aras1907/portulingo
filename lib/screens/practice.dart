import 'package:flutter/material.dart';
import '../data/course.dart';
import '../data/stories.dart';
import '../logic/generator.dart';
import '../state/app_state.dart';
import '../tts.dart';
import '../models.dart';
import '../state/srs.dart' show Strength;
import '../state/story_progress.dart';
import '../widgets/icons.dart';
import 'sounds.dart';
import 'stories.dart';
import 'tenses.dart';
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

  Widget _head(String text) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 10),
        child: Text(text, style: ts(18, color: C.sub)),
      );

  /// Grey when there is nothing to do ([onTap] is null), or nothing new ([read]). [done] adds a check mark.
  Widget _card(Ic icon, String title, String sub, Color c, Color d, VoidCallback? onTap, {bool done = false, bool read = false}) {
    final grey = onTap == null || read;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Chunky(
        color: grey ? C.locked : c,
        edge: grey ? C.lineD : d,
        onTap: onTap,
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          IconTile(icon, size: 52, dim: grey),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: ts(20, color: grey ? C.sub : Colors.white)),
              Text(sub, style: ts(14, color: grey ? C.sub : Colors.white70, w: FontWeight.w700)),
            ]),
          ),
          if (grey && done) Icon(Icons.check_circle_rounded, color: C.sub, size: 26),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([app, storyProgress]),
        builder: (_, _) {
          final any = allLessons.any((l) => app.isDone(l.id));
          final left = leftToLearn(), toFix = left.mistakes(app.mistakes);
          final n = toFix.length, ready = app.reviewWords().length;
          final words = left.words.isNotEmpty, storiesOpen = stories.where((s) => storyUnlocked(s, app.completed)).toList();
          final storiesRead = storiesOpen.isNotEmpty && storiesOpen.every((s) => storyProgress.isDone(s.id));
          const first = 'Finish a lesson first', known = 'Nothing left: you know all these words';
          // Only a choice with nothing in it turns grey; the others stay open.
          String sub(bool open, String text, [String none = known]) => !any ? first : open ? text : words ? none : known;
          final reviewOpen = any && ready > 0, speakOpen = any && words && left.sentences.isNotEmpty, wordsOpen = any && words;
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text('Practice', style: ts(30)),
            const SizedBox(height: 14),
            if (any) const MemoryCard(),
            _head('Review'),
            _card(Ic.brain, 'Daily review', sub(reviewOpen, ready == 1 ? '1 word ready, mixed from all topics' : app.dueCount > ready ? '${app.dueCount} words due, $ready at a time' : '$ready words ready, mixed from all topics', 'Done for now. Nothing to review yet'),
                C.green, C.greenD, reviewOpen ? () => startReview(context) : null, done: any),
            _card(Ic.cards, 'Cartões', sub(reviewOpen, ready == 1 ? '1 card ready, swipe or type' : '$ready cards ready, swipe or type', 'Done for now. No cards waiting'), C.yellowD, _amberD,
                reviewOpen ? () => Navigator.push(context, slideUp(const FlashcardsScreen())) : null, done: any),
            _card(Ic.target, 'Review mistakes', n == 0 ? 'No mistakes to review' : n == 1 ? '1 item to strengthen' : '$n items to strengthen', C.red, C.redD,
                n == 0 ? null : () => _go(context, toFix.take(9).toList(), mistakesTitle), done: any),
            _card(Ic.shuffle, 'Random review', sub(wordsOpen, 'Mix of everything you learned'), C.blue, C.blueD,
                wordsOpen ? () => _go(context, const [], 'Review') : null, done: any),
            _card(Ic.books, 'Words learned', any ? '${app.wordsLearned} words, tap to hear them' : first, C.green, C.greenD,
                any ? () => Navigator.push(context, slideUp(const WordsScreen())) : null),
            _head('Grammar'),
            _card(Ic.bulb, 'Tempos verbais', 'Everyday tenses and verbs, with practice', C.red, C.redD,
                () => Navigator.push(context, slideUp(const TensesScreen()))),
            _head('Listen and speak'),
            if (app.speakingEnabled)
              _card(Ic.mic, 'Speaking practice', sub(speakOpen, 'Say it out loud', 'No sentences left to say'), C.red, C.redD,
                  speakOpen ? () => _session(context, generateSpeakingPractice(), 'Speaking') : null, done: any),
            _card(Ic.headphones, 'Listening practice', sub(wordsOpen, 'Train your ear'), C.blue, C.blueD,
                wordsOpen ? () => _session(context, generateListeningPractice(), 'Listening') : null, done: any),
            _card(Ic.sound, 'Sons', 'Pronunciation guide and sound quiz', C.blueD, const Color(0xFF0F3C7A),
                () => Navigator.push(context, slideUp(const SoundsScreen()))),
            _head('Read and write'),
            _card(Ic.story, 'Histórias', storiesRead ? 'All open stories read. Tap to read again' : 'Short stories with your favourite characters', C.yellowD, _amberD,
                () => Navigator.push(context, slideUp(const StoriesScreen())), done: storiesRead, read: storiesRead),
            _card(Ic.review, 'Ouvir e Escrever', 'Dictation, spelling and comprehension', C.green, C.greenD,
                () => Navigator.push(context, slideUp(const ListenTypeScreen()))),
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
