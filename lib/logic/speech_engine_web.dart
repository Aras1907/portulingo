import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

extension type _Reply._(JSObject _) implements JSObject {
  external int? get progress;
  external bool? get downloaded;
  external bool? get ready;
  external String? get text;
  external JSFloat32Array? get clean;
  external String? get error;
}

extension type _Request._(JSObject _) implements JSObject {
  external factory _Request({String type, JSFloat32Array? samples});
}

/// Web: the same Portuguese model, in a Web Worker (web/speech_worker.js). The model is fetched from
/// Hugging Face once and kept in the browser's cache; audio never leaves the device.
class SpeechEngine {
  static web.Worker? _worker;
  static bool _ready = false;
  static void Function(_Reply)? _listener;

  static web.Worker _start() => _worker ??= web.Worker('speech_worker.js'.toJS)
    ..onmessage = ((web.MessageEvent e) => _listener?.call(e.data as _Reply)).toJS
    ..onerror = ((web.Event _) => _listener?.call(<String, Object>{'error': 'worker failed'}.jsify() as _Reply)).toJS;

  static Future<T> _ask<T>(_Request request, T? Function(_Reply) read, {Duration? timeout}) {
    final done = Completer<T>();
    _listener = (reply) {
      if (done.isCompleted) return;
      if (reply.error != null) return done.completeError(StateError(reply.error!));
      final value = read(reply);
      if (value != null) done.complete(value);
    };
    _start().postMessage(request);
    return timeout == null ? done.future : done.future.timeout(timeout);
  }

  /// Fills the browser cache in the background, so the first try doesn't wait for the download.
  static Future<void> prefetch() async {
    final worker = web.Worker('speech_worker.js'.toJS);
    worker.onmessage = ((web.MessageEvent e) {
      final r = e.data as _Reply;
      if (r.downloaded != null || r.error != null) worker.terminate();
    }).toJS;
    worker.postMessage(_Request(type: 'fetch'));
  }

  /// The web loads the model at the first tap, so that it can't start a second download by itself.
  static Future<void> warm(void Function(String?) status) async {}

  /// Returns true when this took long enough (a download) that the learner should tap again.
  static Future<bool> prepare(void Function(String?) status) async {
    if (_ready) return false;
    var downloading = false;
    try {
      status('Getting the speech model ready…');
      await _ask<bool>(_Request(type: 'load'), (r) {
        final pct = r.progress;
        if (pct != null) {
          downloading = true;
          status('Downloading the speech model, once (160 MB): $pct%');
        }
        return r.ready;
      });
    } catch (_) {
      release();
      rethrow;
    } finally {
      status(null);
    }
    _ready = true;
    return downloading;
  }

  static void release() {
    _worker?.terminate();
    _worker = null;
    _ready = false;
  }

  static Future<String> recognize(Float32List samples) => _ask(
        _Request(type: 'run', samples: samples.toJS),
        (r) => r.text,
        timeout: const Duration(seconds: 90),
      );

  /// [samples] with the background noise removed.
  static Future<Float32List> clean(Float32List samples) => _ask(
        _Request(type: 'clean', samples: samples.toJS),
        (r) => r.clean?.toDart,
        timeout: const Duration(seconds: 30),
      );
}
