import '../models.dart';
import 'pictures.dart';

/// Vocab: pt, English variants separated by '|'. Its picture comes from pictures.dart.
Vocab v(String pt, String en) {
  final meanings = en.split('|');
  return Vocab(pt, meanings, pictureOf(pt, meanings.first));
}

/// Sentence: pt and English variants separated by '|' (first is shown).
Sentence s(String pt, String en) => Sentence(pt.split('|'), en.split('|'));
