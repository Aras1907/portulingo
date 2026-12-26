import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class Speech {
  static final _tts = FlutterTts();
  static Future<void>? _init;

  /// True while the TTS engine is talking (characters use it to animate).
  static final speaking = ValueNotifier<bool>(false);

  /// The text being spoken, so its button can light up.
  static final current = ValueNotifier<String?>(null);

  /// Installed voices for European Portuguese. Hearing several speakers trains the ear better than one.
  static final _voices = <MapEntry<String, String>>[];
  static int get voices => _voices.length;
  static bool varied = true;
  static int _voice = 0;
  static String? _last;

  static Future<void> _useVoice(int i) async {
    _voice = i;
    await _tts.setVoice({'name': _voices[i].key, 'locale': _voices[i].value});
  }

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
        final pt = [
          for (final v in voices)
            if (v is Map && '${v['locale']}'.replaceAll('_', '-').toLowerCase() == 'pt-pt' && !'${v['features']}'.contains('notInstalled')) v,
        ];
        bool offline(Map v) => '${v['network_required']}' != '1' && !'${v['name']}'.contains('network');
        final use = pt.any(offline) ? pt.where(offline) : pt.take(1);
        _voices.addAll({for (final v in use) '${v['name']}': '${v['locale']}'}.entries);
        if (_voices.isNotEmpty) await _useVoice(0);
      }
    } catch (_) {}
  }

  /// Completes when the utterance has finished (or at once if TTS is unavailable); [onDone] fires then too.
  static Future<void> speak(String text, {bool slow = false, void Function()? onDone}) async {
    try {
      await (_init ??= _setup());
      await _tts.setSpeechRate(slow ? 0.25 : 0.45);
      await _tts.stop();
      // A new phrase gets the next voice; repeating it (or slowing it down) keeps the same speaker.
      if (_voices.length > 1 && text != _last) {
        final next = varied ? (_voice + 1) % _voices.length : 0;
        if (next != _voice) await _useVoice(next);
      }
      _last = text;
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
