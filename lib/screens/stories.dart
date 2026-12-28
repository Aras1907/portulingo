import 'package:flutter/material.dart';
import '../characters/characters.dart';
import '../data/course.dart';
import '../data/stories.dart';
import '../state/app_state.dart';
import '../state/story_progress.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import 'story_player.dart';

class StoriesScreen extends StatelessWidget {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Histórias', style: ts(22))),
        body: ListenableBuilder(
          listenable: Listenable.merge([app, storyProgress]),
          builder: (_, _) => ListView(padding: const EdgeInsets.all(20), children: [
            Text('Read and listen to short stories. Tap any word for a hint.', style: ts(14, color: C.sub, w: FontWeight.w700)),
            const SizedBox(height: 16),
            for (final s in stories) _card(context, s),
          ]),
        ),
      );

  Widget _card(BuildContext context, Story s) {
    final open = storyUnlocked(s, app.completed), done = storyProgress.isDone(s.id);
    final unit = s.unlockAfterUnit >= 0 && s.unlockAfterUnit < units.length ? units[s.unlockAfterUnit].title : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Chunky.outline(
        width: double.infinity,
        fill: open && !done ? null : C.locked, // a story already read is grey, and can be read again
        line: C.line,
        edge: C.line,
        onTap: open ? () => Navigator.push(context, slideUp(StoryPlayer(story: s))) : () => toast(context, 'Finish "$unit" to unlock this story'),
        child: Row(children: [
          Opacity(opacity: !open ? .4 : done ? .55 : 1, child: open ? Text(s.emoji, style: const TextStyle(fontSize: 38)) : const Icon(Icons.lock_rounded, size: 38)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.title, style: ts(17, color: open && !done ? C.text : C.sub)),
              Text(s.titleEn, style: ts(13, color: C.sub, w: FontWeight.w700)),
              const SizedBox(height: 6),
              if (open)
                Row(children: [
                  for (final c in s.cast.take(4)) SizedBox(width: 30, height: 34, child: ClipRect(child: OverflowBox(maxWidth: 52, maxHeight: 52, child: CharacterView(castFromId(c), size: 52)))),
                ])
              else
                Text('Finish unit ${s.unlockAfterUnit + 1} to unlock', style: ts(12, color: C.sub)),
            ]),
          ),
          if (done) Column(children: [Icon(Icons.check_circle_rounded, color: C.sub, size: 26), Text('READ', style: ts(11, color: C.sub))])
          else if (open) Text('+$storyXp XP', style: ts(12, color: C.blue)),
        ]),
      ),
    );
  }
}
