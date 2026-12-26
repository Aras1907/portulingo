import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Thin wrapper over speech_to_text: Portuguese recognition, pt-PT first.
class SpeechInput {
  /// Same surface as the on-device version; the browser gives no download, level, language or recording.
  static final status = ValueNotifier<String?>(null);
  static final level = ValueNotifier<double>(0);
  static String? get heardLanguage => null;
  static Uint8List? get recording => null;
  static Future<void> release() async {}
  static Future<void> cancel() => stop();

  static final _stt = SpeechToText();
  static bool? _ok;
  static String? _locale, _fallback;
  static void Function(String? error)? _onEnd;

  /// Known after the first [ensure]; lessons drop speaking exercises when false.
  static bool get unavailable => _ok == false;

  static Future<bool> ensure() async {
    if (_ok == true) return true;
    try {
      _ok = await _stt.initialize(
        onError: (e) => _end(switch (e.errorMsg) {
          'network' => 'error_network',
          'not-allowed' || 'service-not-allowed' => 'error_permission',
          'no-speech' => 'error_no_match',
          final m => m,
        }),
        onStatus: (s) {
          if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) _end(null);
        },
      );
      if (_ok!) {
        final ids = [for (final l in await _stt.locales()) l.localeId];
        // Ask for pt-PT even when it isn't listed: Google's recognizer handles it online, and many phones list
        // only pt-BR or nothing at all. If a recognizer refuses it, _end switches to the listed Portuguese.
        _locale = 'pt-PT';
        _fallback = ids.where((i) => i.toLowerCase().startsWith('pt') && i.replaceAll('-', '_').toLowerCase() != 'pt_pt').firstOrNull;
      }
    } catch (_) {
      _ok = false;
    }
    return _ok!;
  }

  /// Fires once per [listen]: when the recognizer stops, gives up or fails.
  static void _end(String? error) {
    if ((error == 'error_language_not_supported' || error == 'error_language_unavailable') && _fallback != null) {
      _locale = _fallback;
      _fallback = null;
      error = 'error_retry'; // the next tap uses the other locale
    }
    final f = _onEnd;
    _onEnd = null;
    f?.call(error);
  }

  static bool get listening => _stt.isListening;

  /// [onEnd] gets an error code like `error_no_match` / `error_speech_timeout`, or null when it simply finished.
  static Future<void> listen(void Function(String words, bool done) onResult, {void Function(String? error)? onEnd}) async {
    _onEnd = onEnd;
    try {
      await _stt.listen(
        onResult: (r) {
          onResult(r.recognizedWords, r.finalResult);
          if (r.finalResult) _end(null);
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          localeId: _locale,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 3),
        ),
      );
    } catch (_) {
      _end('error_start');
    }
  }

  static Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
    _end(null);
  }
}
