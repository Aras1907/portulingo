import 'package:speech_to_text/speech_to_text.dart';

/// Thin wrapper over speech_to_text: Portuguese (pt_PT, else any pt) recognition.
class SpeechInput {
  static final _stt = SpeechToText();
  static bool? _ok;
  static String? _locale;

  /// Known after the first [ensure]; lessons drop speaking exercises when false.
  static bool get unavailable => _ok == false;

  static Future<bool> ensure() async {
    if (_ok != null) return _ok!;
    try {
      _ok = await _stt.initialize(onError: (_) {});
      if (_ok!) {
        final ls = await _stt.locales();
        final ids = [for (final l in ls) l.localeId];
        _locale = ids.where((i) => i.replaceAll('-', '_').toLowerCase() == 'pt_pt').firstOrNull ??
            ids.where((i) => i.toLowerCase().startsWith('pt')).firstOrNull;
        if (_locale == null) _ok = false; // no Portuguese recognizer on this device
      }
    } catch (_) {
      _ok = false;
    }
    return _ok!;
  }

  static bool get listening => _stt.isListening;

  static Future<void> listen(void Function(String words, bool done) onResult) => _stt.listen(
        onResult: (r) => onResult(r.recognizedWords, r.finalResult),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          localeId: _locale,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 3),
        ),
      );

  static Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
