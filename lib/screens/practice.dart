import 'package:flutter/material.dart';
import '../data/course.dart';
import '../logic/generator.dart';
import '../state/app_state.dart';
import '../tts.dart';
import '../models.dart';
import '../characters/characters.dart';
import 'sounds.dart';
import 'stories.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import 'lesson.dart';
import 'flashcards.dart';
import 'listen_type.dart';

const mistakesTitle = 'Mistakes';

void _go(BuildContext context, List<String> keys, String title) {
  final ls = allLessons.where((l) => app.isDone(l.id));
  final v = [for (final l in ls) ...l.vocab], s = [for (final l in ls) ...l.sentences];
  Navigator.push(context, slideUp(LessonScreen(exercises: generatePractice(keys, v, s), lessonId: null, title: title)));
}

void _session(BuildContext context, List<Exercise> ex, String title) =>
    Navigator.push(context, slideUp(LessonScreen(exercises: ex, lessonId: null, title: title)));

/// Random review session (used by the "practice" shortcut).
void startPractice(BuildContext context) {
  if (!allLessons.any((l) => app.isDone(l.id))) return toast(context, 'Finish a lesson first');
  _go(context, const [], 'Review');
}

class PracticePage extends StatelessWidget {
  const PracticePage({super.key});

  Widget _card(String emoji, String title, String sub, Color c, Color d, VoidCallback? onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Chunky(
          color: onTap == null ? C.locked : c,
          edge: onTap == null ? C.lineD : d,
          onTap: onTap,
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 40)),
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
          final n = app.mistakes.length;
          return ListView(padding: const EdgeInsets.all(20), children: [
            Text('Practice', style: ts(30)),
            const SizedBox(height: 4),
            Text('Finish a session to keep your streak and earn XP!', style: ts(15, color: C.sub, w: FontWeight.w700)),
            if (n == 0 && any) Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(children: [
                const CharacterView(Cast.bolacha, mood: Mood.sleepy, size: 80),
                Expanded(child: Text('Zzz... nada para rever. Bolacha is napping!', style: ts(14, color: C.sub))),
              ]),
            ),
            const SizedBox(height: 20),
            _card('🎧', 'Ouvir e Escrever', 'Listening and typing: dictation, spelling, comprehension', C.green, C.greenD,
                () => Navigator.push(context, slideUp(const ListenTypeScreen()))),
            FutureBuilder<int>(
              future: any ? flashcardsDue() : null,
              builder: (_, snap) => _card('🃏', 'Cartões',
                  !any ? 'Finish a lesson first' : snap.data == 0 ? 'All caught up · come back tomorrow' : '${snap.data ?? '…'} cards ready · swipe or type', C.yellowD, const Color(0xFFA9760A),
                  any ? () => Navigator.push(context, slideUp(const FlashcardsScreen())).then((_) => app.update(() {})) : null),
            ),
            _card('🎯', 'Review mistakes', n == 0 ? 'No mistakes to review. Nice!' : '$n items to strengthen', C.red, C.redD,
                n == 0 || !any ? null : () => _go(context, app.mistakes.take(9).toList(), mistakesTitle)),
            _card('📚', 'Words learned', any ? '${app.wordsLearned} words, tap to hear them' : 'Finish a lesson first', C.green, C.greenD,
                any ? () => Navigator.push(context, slideUp(const WordsScreen())) : null),
            _card('📖', 'Histórias', 'Short stories with your favourite characters', C.yellowD, const Color(0xFFA9760A),
                () => Navigator.push(context, slideUp(const StoriesScreen()))),
            _card('🔤', 'Sons', 'Pronunciation guide and sound quiz', C.blueD, const Color(0xFF0F3C7A),
                () => Navigator.push(context, slideUp(const SoundsScreen()))),
            _card('🎧', 'Listening practice', any ? 'Train your ear' : 'Finish a lesson first', C.blue, C.blueD,
                any ? () => _session(context, generateListeningPractice(), 'Listening') : null),
            if (app.speakingEnabled)
              _card('🗣️', 'Speaking practice', any ? 'Say it out loud' : 'Finish a lesson first', C.red, C.redD,
                  any ? () => _session(context, generateSpeakingPractice(), 'Speaking') : null),
            _card('🔀', 'Random review', any ? 'Mix of everything you learned' : 'Finish a lesson first', C.blue, C.blueD,
                any ? () => _go(context, const [], 'Review') : null),
          ]);
        },
      );
}

class WordsScreen extends StatefulWidget {
  const WordsScreen({super.key});
  @override
  State<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends State<WordsScreen> {
  String q = '';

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
                      leading: Text(v.emoji ?? '💬', style: const TextStyle(fontSize: 28)),
                      title: Text(v.pt, style: ts(18)),
                      subtitle: Text(v.en.first, style: ts(14, color: C.sub, w: FontWeight.w700)),
                      trailing: IconButton(icon: Icon(Icons.volume_up_rounded, color: C.blue), onPressed: () => Speech.speak(v.pt)),
                      onTap: () => Speech.speak(v.pt),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
