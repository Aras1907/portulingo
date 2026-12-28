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

  test('compares words by sound, but another real word is a mistake', () {
    bool all(String heard, String want) => speechWords(heard, [want]).every((w) => w.$2);
    expect(all('valverde', 'Vale Verde'), isTrue); // split differently
    expect(all('quinta feira', 'quinta-feira'), isTrue);
    expect(all('a caza é grande', 'A casa é grande.'), isTrue); // spelt differently, sounds the same
    expect(all('queria um pastele de nata', 'Queria um pastel de nata.'), isTrue); // a small slip
    expect(all('o galo', 'O gato'), isFalse);
    expect(all('obrigada', 'Obrigado'), isFalse);
    expect(all('eu falas', 'Eu falo'), isFalse);
    expect(speechWords('queria um chá', ['Queria um café']).last, ('café', false));
  });

  test('a word counts if any listen heard it, and the clearest one is shown', () {
    const heard = 'e um desse\nde onde vem\nonde és';
    expect(speechWords(heard, ['De onde és?']).every((w) => w.$2), isTrue);
    expect(clearestHearing(heard, ['De onde és?']), 'de onde vem');
    expect(speechMatches('o galo\no galo', ['O gato']), isFalse);
  });

  test('each listen adds silence, and the last one is slower', () {
    final samples = Float32List.fromList(List.filled(sampleRate, .5));
    for (final (n, lead) in [(0, .8), (1, .3), (2, .3)]) {
      final h = hearing(samples, n), start = (lead * sampleRate).round();
      final length = n == 2 ? sampleRate * 115 ~/ 100 : sampleRate;
      expect(h.length, start + length + 2 * sampleRate);
      expect([h[start - 1], h[start], h[start + length - 1], h[start + length]], [0, .5, .5, 0]);
    }
    expect(hearing(Float32List(0), 2).length, sampleRate * 23 ~/ 10);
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

  test('hears someone who speaks softly, further from the phone', () {
    // a voice at about -40 dB over a quiet room
    Float32List tenth(double v) => Float32List.fromList(List.filled(sampleRate ~/ 10, v));
    final ear = SilenceDetector();
    for (var i = 0; i < 3; i++) {
      ear.add(tenth(.001));
    }
    expect(ear.spoke, isFalse);
    for (var i = 0; i < 10; i++) {
      ear.add(tenth(.009));
    }
    expect(ear.spoke, isTrue);
    var done = false;
    for (var i = 0; i < 20 && !done; i++) {
      done = ear.add(tenth(.001));
    }
    expect(done, isTrue);
  });

  test('a quiet room alone is not speech', () {
    final ear = SilenceDetector();
    for (var i = 0; i < 60; i++) {
      ear.add(Float32List.fromList(List.filled(sampleRate ~/ 10, i.isEven ? .002 : .003)));
    }
    expect(ear.spoke, isFalse);
  });

  test('a noisy room is not speech either, a voice above it is', () {
    Float32List tenth(double v) => Float32List.fromList(List.filled(sampleRate ~/ 10, v));
    final ear = SilenceDetector();
    for (var i = 0; i < 30; i++) {
      ear.add(tenth(.012));
    }
    expect(ear.spoke, isFalse);
    for (var i = 0; i < 4; i++) {
      ear.add(tenth(.06));
    }
    expect(ear.spoke, isTrue);
  });

  Uint8List pcm(List<int> v) => (ByteData(v.length * 2)..let((b) {
        for (var i = 0; i < v.length; i++) {
          b.setInt16(i * 2, v[i], Endian.little);
        }
      }))
      .buffer
      .asUint8List();
  List<int> ints(Uint8List b) => [for (var i = 0; i < b.length; i += 2) ByteData.sublistView(b).getInt16(i, Endian.little)];

  test('takes the microphone that hears better', () {
    expect(ints(louderChannel(pcm([1, 100, -2, -300]))), [100, -300]);
    expect(ints(louderChannel(pcm([500, 1, -500, 2]))), [500, -500]);
  });

  test('turns quiet recordings up, leaves loud and silent ones', () {
    final quiet = pcm([for (var i = 0; i < 100; i++) i.isEven ? 1000 : -1000]);
    expect(ints(boosted(quiet)).first, closeTo(22937, 2));
    expect(ints(boosted(pcm(List.filled(100, 100)))).first, 3000); // no more than 30 times
    final loud = pcm(List.filled(100, 30000));
    expect(boosted(loud), loud);
    expect(ints(boosted(pcm([0, 0]))), [0, 0]);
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

  test('in a noisy place it still notices the end of speech', () {
    Float32List tenth(double v) => Float32List.fromList(List.filled(sampleRate ~/ 10, v));
    final ear = SilenceDetector();
    for (var i = 0; i < 8; i++) {
      ear.add(tenth(i.isEven ? .02 : .026));
    }
    for (var i = 0; i < 12; i++) {
      ear.add(tenth(.09));
    }
    expect(ear.spoke, isTrue);
    expect(ear.noisy, isTrue);
    var waited = 0;
    while (!ear.add(tenth(waited.isEven ? .02 : .026))) {
      waited++;
    }
    expect(waited, lessThan(15));
  });

  test('one listen is filtered when it is loud, or always, or never', () {
    int filtered(NoiseFilter f, bool noisy) => listens(f, noisy: noisy).where((l) => l.$2).length;
    expect(filtered(NoiseFilter.auto, false), 0);
    expect(filtered(NoiseFilter.auto, true), 1);
    expect(filtered(NoiseFilter.always, false), 1);
    expect(filtered(NoiseFilter.off, true), 0);
    for (final f in NoiseFilter.values) {
      expect(listens(f, noisy: true).first, (0, false));
    }
    expect(softened(Float32List.fromList([1]), Float32List.fromList([.4, .4])), [closeTo(.85, 1e-6), closeTo(.1, 1e-6)]);
  });
}

extension<T> on T {
  void let(void Function(T) f) => f(this);
}
