import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Synthesised sound effects (16-bit mono PCM WAV generated in memory).
class Sfx {
  static bool enabled = true;

  static const _rate = 22050;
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

  // ------------------------------------------------------------ synthesis

  static Map<String, Uint8List> buildAll() {
    const c5 = 523.25, e5 = 659.25, g5 = 783.99, c6 = 1046.5, e6 = 1318.5, g6 = 1568.0, a3 = 220.0, e4 = 329.63;
    return {
      'correct': _seq([(e5, 0.0, 0.11), (g5 * 1.26, 0.09, 0.26)]),
      'wrong': _seq([(a3, 0.0, 0.12), (a3 * 0.9, 0.14, 0.2)], wave: _soft),
      'lesson': _seq([(c5, 0.0, 0.14), (e5, 0.12, 0.14), (g5, 0.24, 0.14), (c6, 0.36, 0.5)]),
      'tap': _seq([(1800, 0.0, 0.025)], gain: 0.35),
      'match': _seq([(e4 * 2, 0.0, 0.09), (e4 * 3, 0.04, 0.08)], gain: 0.5),
      'levelUp': _seq([(c5, 0, 0.12), (e5, 0.08, 0.12), (g5, 0.16, 0.12), (c6, 0.24, 0.12), (e6, 0.32, 0.12), (g6, 0.4, 0.45)], sparkle: true),
      'streak': _seq([(g5, 0, 0.1), (c6, 0.07, 0.1), (e6, 0.14, 0.1), (g6, 0.21, 0.4)], sparkle: true),
    };
  }

  static double _soft(double ph) => math.sin(ph) + 0.35 * math.sin(2 * ph) * math.sin(ph * 0.5).sign;
  static double _bell(double ph) => math.sin(ph) + 0.25 * math.sin(2 * ph) + 0.1 * math.sin(3 * ph);

  /// Notes are (frequency Hz, start s, duration s).
  static Uint8List _seq(List<(double, double, double)> notes,
      {double Function(double)? wave, double gain = 0.55, bool sparkle = false}) {
    final w = wave ?? _bell;
    final end = notes.map((n) => n.$2 + n.$3).reduce(math.max) + 0.08;
    final out = Float64List((end * _rate).ceil());
    for (final (f, start, dur) in notes) {
      final s0 = (start * _rate).round();
      final n = (dur * _rate).round();
      for (var i = 0; i < n && s0 + i < out.length; i++) {
        final t = i / _rate;
        final attack = math.min(1.0, t / 0.004);
        final tail = math.min(1.0, (dur - t) / 0.02); // fade to zero: no end click
        final decay = math.exp(-t * 6 / dur);
        var x = w(2 * math.pi * f * t);
        if (sparkle) x += 0.3 * math.sin(2 * math.pi * f * 2 * t) * math.exp(-t * 20);
        out[s0 + i] += x * attack * tail.clamp(0.0, 1.0) * decay;
      }
    }
    return encodeWav(out.map((x) => x * gain).toList());
  }

  /// Mono 16-bit PCM WAV at 22050 Hz from samples in -1..1.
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
