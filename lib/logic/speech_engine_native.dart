import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'audio.dart';

/// Android: the Portuguese model through sherpa-onnx in a background isolate. The model ships inside the APK.
class SpeechEngine {
  static const _files = {'encoder.onnx': 154878660, 'decoder.onnx': 617488, 'joiner.onnx': 336817, 'tokens.txt': 6239};
  static const _channel = MethodChannel('portulingo/model');

  static Future<SendPort>? _worker;
  static Future<String>? _dir;
  static int _released = 0;

  /// Nothing to fetch: the model is already in the app.
  static Future<void> prefetch() async {}

  /// Unpacks and loads the model ahead of the first try, which takes seconds.
  static Future<void> warm(void Function(String?) status) async {
    final since = _released;
    await prepare(status);
    if (since == _released) await _send(null);
  }

  /// Unpacks the model on first use. Returns false: recording can start right away.
  static Future<bool> prepare(void Function(String?) status) async {
    try {
      await (_dir ??= _unpack(status));
    } catch (_) {
      _dir = null;
      rethrow;
    }
    return false;
  }

  static Future<String> _unpack(void Function(String?) status) async {
    final base = (await getApplicationSupportDirectory()).path;
    final old = Directory('$base/whisper-base'); // the model of versions before 2.8, 160 MB
    if (await old.exists()) await old.delete(recursive: true);
    final dir = await Directory('$base/speech-pt-1').create(recursive: true);
    status('Getting the speech model ready…');
    try {
      for (final e in _files.entries) {
        await _channel.invokeMethod<void>('copy', {'asset': 'assets/speech/${e.key}', 'path': '${dir.path}/${e.key}', 'bytes': e.value});
      }
      await _channel.invokeMethod<void>('copy', {'asset': 'assets/noise/dpdfnet2.onnx', 'path': '${dir.path}/dpdfnet2.onnx', 'bytes': 10249356});
    } finally {
      status(null);
    }
    return dir.path;
  }

  static void release() {
    _released++;
    _worker?.then((w) => w.send(null));
    _worker = null;
  }

  static Future<String> recognize(Float32List samples) async => await _send(samples) as String;

  /// [samples] with the background noise removed.
  static Future<Float32List> clean(Float32List samples) async => await _send(samples, clean: true) as Float32List;

  /// Null samples only load the model.
  static Future<Object> _send(Float32List? samples, {bool clean = false}) async {
    final worker = await (_worker ??= _spawn());
    final reply = ReceivePort();
    worker.send((samples, clean, reply.sendPort));
    try {
      final r = await reply.first.timeout(const Duration(seconds: 60));
      if (r case (final Object result,)) return result;
      release();
      throw StateError('$r');
    } finally {
      reply.close();
    }
  }

  static Future<SendPort> _spawn() async {
    final ready = ReceivePort();
    await Isolate.spawn(_work, (ready.sendPort, await _dir!));
    return await ready.first as SendPort;
  }

  /// Keeps the model loaded off the UI thread, so the screen stays smooth while it thinks.
  static Future<void> _work((SendPort, String) args) async {
    final (ready, dir) = args;
    final inbox = ReceivePort();
    ready.send(inbox.sendPort);
    sherpa.OnlineRecognizer? recognizer;
    sherpa.OfflineSpeechDenoiser? filter;

    String run(Float32List samples) {
      final r = recognizer!, stream = recognizer.createStream();
      try {
        stream.acceptWaveform(samples: samples, sampleRate: sampleRate);
        stream.inputFinished();
        while (r.isReady(stream)) {
          r.decode(stream);
        }
        return r.getResult(stream).text;
      } finally {
        stream.free();
      }
    }

    await for (final message in inbox) {
      if (message == null) break;
      final (samples, clean, reply) = message as (Float32List?, bool, SendPort);
      try {
        if (clean) {
          sherpa.initBindings();
          filter ??= sherpa.OfflineSpeechDenoiser(sherpa.OfflineSpeechDenoiserConfig(
            model: sherpa.OfflineSpeechDenoiserModelConfig(dpdfnet: sherpa.OfflineSpeechDenoiserDpdfNetModelConfig(model: '$dir/dpdfnet2.onnx'), numThreads: 2, debug: false),
          ));
          reply.send((filter.run(samples: samples!, sampleRate: sampleRate).samples,));
          continue;
        }
        if (recognizer == null) {
          sherpa.initBindings();
          recognizer = sherpa.OnlineRecognizer(sherpa.OnlineRecognizerConfig(
            model: sherpa.OnlineModelConfig(
              transducer: sherpa.OnlineTransducerModelConfig(encoder: '$dir/encoder.onnx', decoder: '$dir/decoder.onnx', joiner: '$dir/joiner.onnx'),
              tokens: '$dir/tokens.txt',
              numThreads: 2,
              debug: false,
            ),
            enableEndpoint: false,
          ));
        }
        reply.send((samples == null ? '' : run(samples).trim(),));
      } catch (e) {
        reply.send('$e');
      }
    }
    recognizer?.free();
    filter?.free();
    inbox.close();
  }
}
