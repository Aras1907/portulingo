import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Sound effects: real marimba and hand chimes, built by tool/sounds.py from public domain (CC0) recordings.
class Sfx {
  static bool enabled = true;

  static const names = [
    'tap', 'match', 'correct', 'wrong', 'lesson', 'levelUp', 'streak', //
    'combo0', 'combo1', 'combo2', 'combo3', 'combo4', 'combo5', 'combo6', 'combo7',
  ];

  static final Map<String, AudioPlayer> _players = {};
  static Future<void>? _init;

  // Browsers open one audio channel per player, and Safari allows only a few: the web app shares three.
  static final List<AudioPlayer> _web = [];
  static int _next = 0;

  static Future<void> init() => _init ??= kIsWeb ? Future.value() : _setup();

  /// One ready player per sound, so a sound starts with the tap that caused it.
  static Future<void> _setup() async {
    // Play along with other apps: a tap sound must not pause someone's music or video.
    final mix = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();
    for (final name in names) {
      try {
        final p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setAudioContext(mix);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(AssetSource('sfx/$name.wav'));
        _players[name] = p;
      } catch (_) {} // this sound stays silent
    }
  }

  static Future<void> _play(String name) async {
    if (!enabled) return;
    try {
      if (kIsWeb) {
        if (_web.length < 3) _web.add(AudioPlayer()..setReleaseMode(ReleaseMode.stop));
        return await _web[_next++ % _web.length].play(AssetSource('sfx/$name.wav'));
      }
      final p = _players[name];
      if (p == null) return await init();
      await p.stop();
      await p.resume();
    } catch (_) {}
  }

  static void correct() => _play('correct');
  static void wrong() => _play('wrong');
  static void lessonComplete() => _play('lesson');
  static void tap() => _play('tap');
  static void match() => _play('match');
  static void levelUp() => _play('levelUp');
  static void streak() => _play('streak');

  /// Rises with the run of correct answers (n = 2 is the first combo step), capped at 8 steps.
  static void combo(int n) => _play('combo${(n - 2).clamp(0, 7)}');
}
