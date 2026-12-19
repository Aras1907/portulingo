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
      // sounds are synthesised lazily on first play (see _play), so startup stays cheap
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
      final bytes = _bytes[k] ??= _defs[k]!();
      final p = _pool[_next++ % _pool.length];
      p
          .play(BytesSource(bytes, mimeType: 'audio/wav'), volume: 0.8)
          .catchError((_) {});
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
  static void achievement() => _play('achievement');

  /// Rises with the run of correct answers (n = 2 is the first combo step), capped at 8 steps.
  static void combo(int n) => _play('combo${(n - 2).clamp(0, 7)}');

  // ------------------------------------------------------------ synthesis

  static const _c5 = 523.25,
      _e5 = 659.25,
      _g5 = 783.99,
      _c6 = 1046.5,
      _e6 = 1318.5,
      _g6 = 1568.0;

  // Notes are (Hz, start s, duration s, amplitude).
  static final Map<String, Uint8List Function()> _defs = {
    // soft two-note rising chime (G5 -> C6)
    'correct': () =>
        _seq([(_g5, 0.0, 0.22, 1), (_c6, 0.11, 0.32, 1)], peak: 0.4),
    // gentle low descending bonk, deliberately quiet and short
    'wrong': () =>
        _seq([(275.0, 0.0, 0.16, 1), (220.0, 0.13, 0.26, 1)], peak: 0.3),
    // rising arpeggio resolving on a held major chord
    'lesson': () => _seq([
      (_c5, 0.0, 0.3, 1),
      (_e5, 0.11, 0.3, 1),
      (_g5, 0.22, 0.3, 1),
      (_c6, 0.33, 0.9, 1),
      (_e6, 0.33, 0.8, 0.5),
      (_g5, 0.33, 0.8, 0.5),
    ], peak: 0.45),
    'tap': () => _seq([(1200, 0.0, 0.03, 1)], peak: 0.15),
    'match': () =>
        _seq([(989.0, 0.0, 0.08, 1), (1318.5, 0.04, 0.1, 1)], peak: 0.25),
    'levelUp': () => _seq([
      (_c5, 0, 0.2, 1),
      (_e5, 0.08, 0.2, 1),
      (_g5, 0.16, 0.2, 1),
      (_c6, 0.24, 0.2, 1),
      (_e6, 0.32, 0.2, 1),
      (_g6, 0.4, 0.6, 1),
    ], peak: 0.4),
    'streak': () => _seq([
      (_g5, 0, 0.18, 1),
      (_c6, 0.07, 0.18, 1),
      (_e6, 0.14, 0.18, 1),
      (_g6, 0.21, 0.5, 1),
    ], peak: 0.4),
    // bright marimba-bell arpeggio, a full chord bloom and a tiny shimmer tail (about 1.3 s)
    'achievement': () => _seq([
      (_c5, 0.00, 0.35, 1),
      (_e5, 0.07, 0.35, 1),
      (_g5, 0.14, 0.35, 1),
      (_c6, 0.21, 0.4, 1),
      (_e6, 0.28, 0.45, 1),
      (_g5, 0.36, 0.9, 0.6),
      (_c6, 0.36, 0.9, 0.7),
      (_e6, 0.36, 0.9, 0.7),
      (_g6, 0.36, 1.0, 0.8),
      (2093.0, 0.50, 0.7, 0.18),
      (2637.0, 0.58, 0.7, 0.14),
      (3136.0, 0.66, 0.6, 0.1),
    ], peak: 0.5),
    for (var i = 0; i < 8; i++)
      // major-pentatonic climb: C5 D5 E5 G5 A5 C6 D6 E6
      'combo$i': () {
        final f = _c5 * math.pow(2, const [0, 2, 4, 7, 9, 12, 14, 16][i] / 12);
        return _seq([(f, 0.0, 0.16, 1), (f * 1.5, 0.06, 0.24, 1)], peak: 0.35);
      },
  };

  static Map<String, Uint8List> buildAll() => {
    for (final e in _defs.entries) e.key: e.value(),
  };

  // marimba/bell partials: (frequency ratio, level, decay speed); upper partials die faster
  static const _partials = [
    (1.0, 1.0, 1.0),
    (2.0, 0.28, 1.8),
    (3.0, 0.1, 2.6),
    (4.2, 0.05, 3.5),
  ];

  static Uint8List _seq(
    List<(double, double, double, double)> notes, {
    double peak = 0.4,
  }) {
    final end = notes.map((n) => n.$2 + n.$3).reduce(math.max) + 0.02;
    final out = Float64List((end * _rate).ceil());
    for (final (f, start, dur, amp) in notes) {
      final s0 = (start * _rate).round();
      final n = (dur * _rate).round();
      for (var i = 0; i < n && s0 + i < out.length; i++) {
        final t = i / _rate;
        final a = math.min(1.0, t / 0.008), attack = a * a; // smooth start
        final tail = math.min(
          1.0,
          (dur - t) / 0.04,
        ); // fade to zero: no end click
        var v = 0.0;
        for (final (r, lv, dc) in _partials) {
          if (f * r < 11000) {
            v +=
                lv *
                math.exp(-t * 6 * dc / dur) *
                math.sin(2 * math.pi * f * r * t);
          }
        }
        out[s0 + i] += v * attack * tail * amp;
      }
    }
    var m = 0.0;
    for (final x in out) {
      if (x.abs() > m) m = x.abs();
    }
    final k = m == 0 ? 0.0 : peak / m; // normalise so every sound has a comparable, never-clipping level
    return encodeWav([for (final x in out) x * k]);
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
      b.setInt16(
        44 + i * 2,
        (samples[i].clamp(-1.0, 1.0) * 32767).round(),
        Endian.little,
      );
    }
    return b.buffer.asUint8List();
  }
}
