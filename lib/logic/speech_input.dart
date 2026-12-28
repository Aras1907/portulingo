import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'audio.dart';
import 'speech_engine_web.dart' if (dart.library.io) 'speech_engine_native.dart';

/// Offline speech recognition with Kroko's Portuguese model (a streaming Zipformer) through sherpa-onnx, on
/// Android and the web. Audio never leaves the device. It checks that the words are understood, not the accent.
class SpeechInput {
  /// What is taking time ("Downloading…", "Checking…"), or null.
  static final status = ValueNotifier<String?>(null);

  /// Microphone loudness while listening, 0..1.
  static final level = ValueNotifier<double>(0);

  /// The last try as a WAV file, so the learner can compare it with the model voice.
  static Uint8List? recording;

  static NoiseFilter filter = NoiseFilter.auto;

  /// Whether the last try was made in a noisy place.
  static bool noisy = false;

  static bool? _ok;
  static bool get unavailable => _ok == false;
  static bool get listening => _sub != null;

  static AudioRecorder? _rec;
  static StreamSubscription<Uint8List>? _sub;
  static Timer? _watchdog;
  static void Function()? _finish;
  static int _session = 0;

  static Future<bool> ensure() async {
    if (_ok == true) return true;
    try {
      _rec ??= AudioRecorder();
      // Only asks whether this device can record; the permission prompt waits for the first tap.
      _ok = await _rec!.isEncoderSupported(AudioEncoder.pcm16bits);
    } catch (_) {
      _ok = false;
    }
    return _ok!;
  }

  /// Gets the model ready while the learner reads the sentence. Failures show at the first try.
  static Future<void> warm() async {
    try {
      await SpeechEngine.warm((s) => status.value = s);
    } catch (_) {}
  }

  /// [onEnd] gets an `error_*` code, or null when it simply finished. The first call may only download.
  /// The words come as one line per listen; it listens again until [enough] is satisfied or [listens] runs out.
  static Future<void> listen(void Function(String words, bool done) onResult, {required bool Function(String words) enough, void Function(String? error)? onEnd}) async {
    final session = ++_session;
    var ended = false;
    void end(String? error) {
      if (ended) return;
      ended = true;
      status.value = null;
      if (session == _session) onEnd?.call(error);
    }

    recording = null;
    noisy = false;
    try {
      try {
        if (await SpeechEngine.prepare((s) => status.value = s)) return end('error_retry_ready');
      } catch (_) {
        return end('error_download');
      }
      if (session != _session) return;
      _rec ??= AudioRecorder();
      if (!await _rec!.hasPermission()) return end('error_permission');
      // On phones: the far-field recording mode, automatic gain, and both microphones where there are two.
      const phone = !kIsWeb;
      final stream = await _rec!.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: phone ? 2 : 1,
        autoGain: true,
        androidConfig: AndroidRecordConfig(audioSource: AndroidAudioSource.camcorder),
      ));
      if (session != _session) {
        await _rec!.stop();
        return;
      }

      final pcm = BytesBuilder(copy: false);
      final ear = SilenceDetector();
      _finish = () async {
        _finish = null;
        _watchdog?.cancel();
        await _sub?.cancel();
        _sub = null;
        level.value = 0;
        try {
          await _rec?.stop();
          if (session != _session) return;
          noisy = ear.noisy;
          if (!ear.spoke) return end(ear.silentInput ? 'error_silent_mic' : 'error_no_match');
          final raw = pcm.takeBytes();
          final bytes = boosted(phone ? louderChannel(raw) : raw);
          recording = wavFromPcm16(bytes);
          status.value = 'Checking your pronunciation…';
          final samples = samplesFromPcm16(bytes);
          var text = '';
          Float32List? filtered;
          for (final (n, clean) in listens(filter, noisy: noisy)) {
            if (enough(text)) break;
            if (clean) {
              status.value = 'Filtering out the noise…';
              try {
                filtered = softened(await SpeechEngine.clean(samples), samples);
              } catch (_) {
                // the plain recording still counts
              }
              if (session != _session) return;
            }
            final words = await SpeechEngine.recognize(hearing(filtered != null && clean ? filtered : samples, n));
            if (session != _session) return;
            if (words.isNotEmpty) text = text.isEmpty ? words : '$text\n$words';
          }
          status.value = null;
          if (text.isEmpty) return end('error_no_match');
          onResult(text, true);
          end(null);
        } catch (_) {
          end('error_engine');
        }
      };
      _sub = stream.listen(
        (chunk) {
          pcm.add(chunk);
          final samples = samplesFromPcm16(phone ? louderChannel(chunk) : chunk);
          final done = ear.add(samples);
          level.value = min(1, sqrt(ear.rms) * 2.5); // shows soft speech too
          if (done) _finish?.call();
        },
        onError: (_) => _finish?.call(),
        onDone: () => _finish?.call(),
      );
      // A dead microphone can deliver no data at all.
      _watchdog = Timer(const Duration(seconds: 13), () => _finish?.call());
    } catch (_) {
      end('error_start');
    }
  }

  /// Stops recording and checks what was said.
  static Future<void> stop() async => _finish?.call();

  /// Drops the current try without checking it.
  static Future<void> cancel() async {
    _session++;
    status.value = null;
    _finish?.call();
  }

  /// Frees the model's memory (a few hundred MB). Call when the lesson closes.
  static Future<void> release() async {
    await cancel();
    SpeechEngine.release();
  }

  /// Gets the model onto the device ahead of the first try (the web app downloads it here).
  static Future<void> prefetch() => SpeechEngine.prefetch().catchError((_) {});
}
