import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'audio.dart';

/// Offline speech recognition with Whisper base (int8) through sherpa-onnx.
/// The model is downloaded once; audio never leaves the device. Whisper has one Portuguese for both
/// Portugal and Brazil, so this checks that the words are understood, not the accent.
class SpeechInput {
  static const _base = 'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-base/resolve/bb53ee204431c90d314c1cc08d28d23e5b7927cc';

  /// File name -> (bytes, sha256 or null for the small text file).
  static const _files = <String, (int, String?)>{
    'base-encoder.int8.onnx': (29120534, '0b8fb1304b6109976038efff5ace81720e00386f3ff6b54ee8c75291ca0a1e11'),
    'base-decoder.int8.onnx': (130672026, '9759d217388a01b3a4c7c15533201067b48ae819c4daafc8624e64b9409dc02d'),
    'base-tokens.txt': (816730, null),
  };

  /// What is taking time ("Downloading…", "Checking…"), or null.
  static final status = ValueNotifier<String?>(null);

  /// Microphone loudness while listening, 0..1.
  static final level = ValueNotifier<double>(0);

  /// Language Whisper heard in the last try, e.g. `pt` or `en`.
  static String? heardLanguage;

  /// The last try as a WAV file, so the learner can compare it with the model voice.
  static Uint8List? recording;

  static bool? _ok;
  static bool get unavailable => _ok == false;
  static bool get listening => _sub != null;

  static AudioRecorder? _rec;
  static StreamSubscription<Uint8List>? _sub;
  static Timer? _watchdog;
  static void Function()? _finish;
  static SendPort? _worker;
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

  static Future<Directory> _modelDir() async => Directory('${(await getApplicationSupportDirectory()).path}/whisper-base').create(recursive: true);

  static Future<bool> _downloaded(Directory dir) async {
    for (final e in _files.entries) {
      final f = File('${dir.path}/${e.key}');
      if (!await f.exists() || await f.length() != e.value.$1) return false;
    }
    return true;
  }

  static Future<void> _download(Directory dir) async {
    final total = _files.values.fold(0, (a, f) => a + f.$1);
    var got = 0, shown = -1;
    final client = http.Client();
    try {
      for (final e in _files.entries) {
        final file = File('${dir.path}/${e.key}');
        if (await file.exists() && await file.length() == e.value.$1) {
          got += e.value.$1;
          continue;
        }
        final part = File('${file.path}.part');
        final res = await client.send(http.Request('GET', Uri.parse('$_base/${e.key}'))).timeout(const Duration(seconds: 30));
        if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
        final sink = part.openWrite();
        try {
          await sink.addStream(res.stream.timeout(const Duration(seconds: 30)).map((chunk) {
            got += chunk.length;
            final pct = got * 100 ~/ total;
            if (pct != shown) status.value = 'Downloading the speech model, once (${total ~/ 1000000} MB): ${shown = pct}%';
            return chunk;
          }));
        } finally {
          await sink.close();
        }
        final sum = e.value.$2;
        if (await part.length() != e.value.$1 || (sum != null && '${await sha256.bind(part.openRead()).first}' != sum)) {
          await part.delete();
          throw const HttpException('damaged download');
        }
        await part.rename(file.path);
      }
    } finally {
      client.close();
    }
  }

  /// [onEnd] gets an `error_*` code, or null when it simply finished. The first call may only download.
  static Future<void> listen(void Function(String words, bool done) onResult, {void Function(String? error)? onEnd}) async {
    final session = ++_session;
    var ended = false;
    void end(String? error) {
      if (ended) return;
      ended = true;
      status.value = null;
      if (session == _session) onEnd?.call(error);
    }

    heardLanguage = null;
    recording = null;
    try {
      final dir = await _modelDir();
      if (!await _downloaded(dir)) {
        try {
          await _download(dir);
        } catch (_) {
          return end('error_download');
        }
        return end('error_retry_ready');
      }
      if (session != _session) return;
      _rec ??= AudioRecorder();
      if (!await _rec!.hasPermission()) return end('error_permission');
      final stream = await _rec!.startStream(const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: sampleRate, numChannels: 1));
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
          if (!ear.spoke) return end(ear.silentInput ? 'error_silent_mic' : 'error_no_match');
          final bytes = pcm.takeBytes();
          recording = wavFromPcm16(bytes);
          status.value = 'Checking your pronunciation…';
          final (text, lang) = await _recognize(dir, samplesFromPcm16(bytes));
          if (session != _session) return;
          heardLanguage = lang;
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
          final samples = samplesFromPcm16(chunk);
          final done = ear.add(samples);
          level.value = min(1, ear.rms * 8);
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
    _worker?.send(null);
    _worker = null;
  }

  static Future<(String, String)> _recognize(Directory dir, Float32List samples) async {
    var worker = _worker;
    if (worker == null) {
      final ready = ReceivePort();
      await Isolate.spawn(_work, (ready.sendPort, dir.path));
      worker = _worker = await ready.first as SendPort;
    }
    final reply = ReceivePort();
    worker.send((samples, reply.sendPort));
    final r = await reply.first.timeout(const Duration(seconds: 60));
    reply.close();
    if (r case (final String text, final String lang)) return (text, lang);
    _worker?.send(null);
    _worker = null;
    throw StateError('$r');
  }

  /// Keeps the model loaded off the UI thread, so the screen stays smooth while it thinks.
  static Future<void> _work((SendPort, String) args) async {
    final (ready, dir) = args;
    final inbox = ReceivePort();
    ready.send(inbox.sendPort);
    sherpa.OfflineRecognizer? recognizer;

    sherpa.OfflineRecognizerConfig config(String language) => sherpa.OfflineRecognizerConfig(
          model: sherpa.OfflineModelConfig(
            whisper: sherpa.OfflineWhisperModelConfig(encoder: '$dir/base-encoder.int8.onnx', decoder: '$dir/base-decoder.int8.onnx', language: language, task: 'transcribe'),
            tokens: '$dir/base-tokens.txt',
            numThreads: 2,
            debug: false,
          ),
        );

    sherpa.OfflineRecognizerResult run(Float32List samples) {
      final r = recognizer!;
      final stream = r.createStream();
      try {
        stream.acceptWaveform(samples: samples, sampleRate: sampleRate);
        r.decode(stream);
        return r.getResult(stream);
      } finally {
        stream.free();
      }
    }

    await for (final message in inbox) {
      if (message == null) break;
      final (Float32List samples, SendPort reply) = message as (Float32List, SendPort);
      try {
        if (recognizer == null) {
          sherpa.initBindings();
          recognizer = sherpa.OfflineRecognizer(config(''));
        }
        // First let Whisper name the language. Only if it isn't Portuguese, listen again as Portuguese.
        var result = run(samples);
        final lang = result.lang.replaceAll(RegExp(r'[<>|]'), '');
        if (lang != 'pt') {
          recognizer.setConfig(config('pt'));
          result = run(samples);
          recognizer.setConfig(config(''));
        }
        reply.send((result.text.trim(), lang));
      } catch (e) {
        reply.send('$e');
      }
    }
    recognizer?.free();
    inbox.close();
  }
}
