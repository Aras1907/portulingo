/// Speech recognition: an on-device Whisper model on Android, the browser's recognizer on the web.
library;

export 'speech_input_web.dart' if (dart.library.io) 'speech_input_native.dart';
