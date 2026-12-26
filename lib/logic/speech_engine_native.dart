import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'audio.dart';

/// Android: Whisper through sherpa-onnx in a background isolate. The model ships inside the APK.
class SpeechEngine {
  static const _files = {'base-encoder.int8.onnx': 29120534, 'base-decoder.int8.onnx': 130672026, 'base-tokens.txt': 816730};
  static const _channel = MethodChannel('portulingo/model');

  static SendPort? _worker;
  static String? _dir;

  /// Nothing to fetch: the model is already in the app.
  static Future<void> prefetch() async {}

  /// Unpacks the model on first use. Returns false: recording can start right away.
  static Future<bool> prepare(void Function(String?) status) async {
    if (_dir != null) return false;
    final dir = await Directory('${(await getApplicationSupportDirectory()).path}/whisper-base').create(recursive: true);
    status('Getting the speech model ready…');
    for (final e in _files.entries) {
      await _channel.invokeMethod<void>('copy', {'asset': 'assets/whisper/${e.key}', 'path': '${dir.path}/${e.key}', 'bytes': e.value});
    }
    status(null);
    _dir = dir.path;
    return false;
  }

  static void release() {
    _worker?.send(null);
    _worker = null;
  }

  static Future<(String, String)> recognize(Float32List samples) async {
    var worker = _worker;
    if (worker == null) {
      final ready = ReceivePort();
      await Isolate.spawn(_work, (ready.sendPort, _dir!));
      worker = _worker = await ready.first as SendPort;
    }
    final reply = ReceivePort();
    worker.send((samples, reply.sendPort));
    final r = await reply.first.timeout(const Duration(seconds: 60));
    reply.close();
    if (r case (final String text, final String lang)) return (text, lang);
    release();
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
