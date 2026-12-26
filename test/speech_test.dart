import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/logic/audio.dart';
import 'package:portulingo/logic/checker.dart';

void main() {
  test('marks each expected word as heard or missed', () {
    expect(speechWords('bom dia como esta', ['Bom dia, como estás?']), [('Bom', true), ('dia,', true), ('como', true), ('estás?', false)]);
    expect(speechWords('Até amanhã!', ['Adeus.', 'Até amanhã.']).every((w) => w.$2), isTrue);
    expect(speechWords('', ['Olá']), [('Olá', false)]);
  });

  test('stops after a pause that follows speech, not before', () {
    Float32List second(double v) => Float32List.fromList(List.filled(sampleRate, v));
    final ear = SilenceDetector();
    expect(ear.add(second(.001)), isFalse);
    expect(ear.add(second(.2)), isFalse);
    expect(ear.spoke, isTrue);
    expect(ear.add(second(.001)), isFalse);
    expect(ear.add(second(.001)), isTrue);
  });

  test('tells a dead microphone apart', () {
    final ear = SilenceDetector();
    expect(ear.add(Float32List(sampleRate * 6)), isTrue);
    expect(ear.silentInput, isTrue);
  });

  test('wraps PCM in a WAV header', () {
    final wav = wavFromPcm16(Uint8List.fromList([0, 64, 0, 192]));
    expect(wav.length, 48);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(samplesFromPcm16(wav.sublist(44)), [.5, -.5]);
  });
}
