import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Synthesised sound effects (16-bit mono PCM WAV generated in memory).
class Sfx {
  static bool enabled = true;

  static const _rate = 44100;
  static final Map<String, Uint8List> _bytes = {};
  static final List<AudioPlayer> _pool = [];
  static int _next = 0;
  static Future<void>? _init;

  static Future<void> init() => _init ??= _setup();

  static Future<void> _setup() async {
    try {
      _bytes.addAll(buildAll());
      // shortcut: PlayerMode.lowLatency (SoundPool) rejects BytesSource on Android, so
      // use the default media player; upgrade if audioplayers adds support.
      for (var i = 0; i < 5; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
    } catch (_) {
      _pool.clear();
    }
  }

  static void _play(String k) {
    if (!enabled) return;
    if (_pool.isEmpty) {
      init();
      return;
    }
    try {
      final p = _pool[_next++ % _pool.length];
      p.play(BytesSource(_bytes[k]!, mimeType: 'audio/wav'), volume: 0.8).catchError((_) {});
    } catch (_) {}
  }

  static void correct() => _play('correct');
  static void wrong() => _play('wrong');
  static void lessonComplete() => _play('lesson');
  static void tap() => _play('tap');
  static void match() => _play('match');
  static void levelUp() => _play('levelUp');
  static void streak() => _play('streak');
  /// Big reward moment (session done, milestone, achievement unlocked).
  static void achievement() => _play('levelUp');

  // ------------------------------------------------------------ synthesis

  static Map<String, Uint8List> buildAll() {
    const c5 = 523.25, e5 = 659.25, g5 = 783.99, c6 = 1046.5, e6 = 1318.5, g6 = 1568.0, a3 = 220.0, e4 = 329.63;
    return {
      // soft two-note rising chime (G5 -> C6)
      'correct': _seq([(g5, 0.0, 0.22), (c6, 0.11, 0.3)], gain: 0.4),
      // gentle low descending bonk
      'wrong': _seq([(a3 * 1.25, 0.0, 0.16), (a3, 0.13, 0.24)], gain: 0.4),
      'lesson': _seq([(c5, 0.0, 0.2), (e5, 0.12, 0.2), (g5, 0.24, 0.2), (c6, 0.36, 0.5)], gain: 0.3),
      'tap': _seq([(1200, 0.0, 0.03)], gain: 0.2),
      'match': _seq([(e4 * 3, 0.0, 0.07), (e4 * 4, 0.04, 0.08)], gain: 0.25),
      'levelUp': _seq([(c5, 0, 0.18), (e5, 0.08, 0.18), (g5, 0.16, 0.18), (c6, 0.24, 0.18), (e6, 0.32, 0.18), (g6, 0.4, 0.5)], gain: 0.25),
      'streak': _seq([(g5, 0, 0.16), (c6, 0.07, 0.16), (e6, 0.14, 0.16), (g6, 0.21, 0.45)], gain: 0.3),
    };
  }

  // sine plus soft 2nd/3rd partials: bell-like, no harsh content
  static double _bell(double ph) => math.sin(ph) + 0.2 * math.sin(2 * ph) + 0.06 * math.sin(3 * ph);

  /// Notes are (frequency Hz, start s, duration s).
  static Uint8List _seq(List<(double, double, double)> notes, {double gain = 0.4}) {
    final end = notes.map((n) => n.$2 + n.$3).reduce(math.max) + 0.02;
    final out = Float64List((end * _rate).ceil());
    for (final (f, start, dur) in notes) {
      final s0 = (start * _rate).round();
      final n = (dur * _rate).round();
      for (var i = 0; i < n && s0 + i < out.length; i++) {
        final t = i / _rate;
        final a = math.min(1.0, t / 0.005), attack = a * a; // smooth start
        final tail = math.min(1.0, (dur - t) / 0.03); // fade to zero: no end click
        out[s0 + i] += _bell(2 * math.pi * f * t) * attack * tail * math.exp(-t * 7 / dur);
      }
    }
    return encodeWav(out.map((x) => x * gain).toList());
  }

  /// Mono 16-bit PCM WAV at 44.1 kHz from samples in -1..1.
  static Uint8List encodeWav(List<double> samples) {
    final len = samples.length * 2;
    final b = ByteData(44 + len);
    void tag(int o, String s) {
      for (var i = 0; i < 4; i++) {
        b.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    b.setUint32(4, 36 + len, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    b.setUint32(16, 16, Endian.little);
    b.setUint16(20, 1, Endian.little);
    b.setUint16(22, 1, Endian.little);
    b.setUint32(24, _rate, Endian.little);
    b.setUint32(28, _rate * 2, Endian.little);
    b.setUint16(32, 2, Endian.little);
    b.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    b.setUint32(40, len, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      b.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
    }
    return b.buffer.asUint8List();
  }
}
