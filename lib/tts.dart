import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class Speech {
  static final _tts = FlutterTts();
  static Future<void>? _init;

  /// True while the TTS engine is talking (characters use it to animate).
  static final speaking = ValueNotifier<bool>(false);

  /// The text being spoken, so its button can light up.
  static final current = ValueNotifier<String?>(null);

  static Future<void> _setup() async {
    try {
      _tts.setStartHandler(() => speaking.value = true);
      _tts.setCompletionHandler(() => speaking.value = false);
      _tts.setCancelHandler(() => speaking.value = false);
      _tts.setErrorHandler((_) => speaking.value = false);
      await _tts.awaitSpeakCompletion(true);
      await _tts.setLanguage('pt-PT');
      final voices = await _tts.getVoices;
      if (voices is List) {
        for (final v in voices) {
          final loc = (v is Map ? '${v['locale']}' : '').replaceAll('_', '-').toLowerCase();
          if (loc == 'pt-pt') {
            await _tts.setVoice({'name': '${v['name']}', 'locale': '${v['locale']}'});
            break;
          }
        }
      }
    } catch (_) {}
  }

  /// Completes when the utterance has finished (or at once if TTS is unavailable); [onDone] fires then too.
  static Future<void> speak(String text, {bool slow = false, void Function()? onDone}) async {
    try {
      await (_init ??= _setup());
      await _tts.setSpeechRate(slow ? 0.25 : 0.45);
      await _tts.stop();
      current.value = text;
      await _tts.speak(text);
    } catch (_) {
      speaking.value = false; // TTS engine unavailable: stay silent.
    }
    if (current.value == text) current.value = null;
    onDone?.call();
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    speaking.value = false;
    current.value = null;
  }
}
