import 'package:flutter/material.dart';

class Vocab {
  final String pt;
  final List<String> en; // accepted English, first is shown
  final String? emoji;
  const Vocab(this.pt, this.en, this.emoji);
}

class Sentence {
  final List<String> pt, en; // accepted translations, first is shown
  const Sentence(this.pt, this.en);
}

class Lesson {
  final String id, name;
  final List<Vocab> vocab;
  final List<Sentence> sentences;
  const Lesson(this.id, this.name, this.vocab, this.sentences);
}

class Unit {
  final String title, desc, tips;
  final Color color, dark;
  final List<Lesson> lessons;
  const Unit(this.title, this.desc, this.tips, this.color, this.dark, this.lessons);

  /// 7 for the unit with lessons u7l1, u7l2... Stays the same wherever the unit stands on the path.
  int get number => int.parse(RegExp(r'\d+').stringMatch(lessons.first.id)!);
}

enum ExType { pick, listenPick, bank, match, listenType, blank, type, speak, tapHear, chat }

class Exercise {
  final ExType type;
  final String prompt;
  final String key; // item key for the mistakes list
  final String? speak; // Portuguese text to read aloud
  final String? sentence; // blank sentence / text shown above the input
  final List<String> options; // pick/blank options, or word-bank tiles
  final bool emojiOptions;
  final List<String> answers; // accepted answers
  final String display; // answer shown on wrong
  final List<(String, String)> pairs; // match: (pt, en)
  final String? gloss; // English translation of [sentence] (speak/chat)
  final List<String> labels; // emoji pick: English caption per option (parallel to [options])
  final String? word; // the one word this tests, when [key] is a whole sentence
  final bool intro; // first exposure of a new word (shows the NEW WORD badge)
  const Exercise({
    required this.type,
    required this.prompt,
    required this.key,
    required this.answers,
    required this.display,
    this.speak,
    this.sentence,
    this.options = const [],
    this.emojiOptions = false,
    this.pairs = const [],
    this.gloss,
    this.labels = const [],
    this.intro = false,
    this.word,
  });
}

/// Prompt of the exercises typed in English; all other typed answers are Portuguese.
const typeEnPrompt = 'Write this in English';
