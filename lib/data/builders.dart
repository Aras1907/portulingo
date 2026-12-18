import '../models.dart';

/// Vocab: pt, English variants separated by '|', optional emoji.
Vocab v(String pt, String en, [String? emoji]) => Vocab(pt, en.split('|'), emoji);

/// Sentence: pt and English variants separated by '|' (first is shown).
Sentence s(String pt, String en) => Sentence(pt.split('|'), en.split('|'));
