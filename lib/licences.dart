import 'package:flutter/foundation.dart';

/// Credits for bundled work that is not a Dart package, shown under Open-source licences.
void registerLicences() => LicenseRegistry.addLicense(() async* {
      yield const LicenseEntryWithLineBreaks(['Kroko-ASR (Portuguese speech model)'],
          'Portuguese community speech model by Banafo / Kroko (https://kroko.ai), licensed under CC BY-SA.\n\nhttps://huggingface.co/Banafo/Kroko-ASR\n\nUsed unmodified, in sherpa-onnx format.');
    });
