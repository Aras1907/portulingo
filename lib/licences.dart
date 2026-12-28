import 'package:flutter/foundation.dart';

/// Credits for bundled work that is not a Dart package, shown under Open-source licences.
void registerLicences() => LicenseRegistry.addLicense(() async* {
      yield const LicenseEntryWithLineBreaks(['Kroko-ASR (Portuguese speech model)'],
          'Portuguese community speech model by Banafo / Kroko (https://kroko.ai), licensed under CC BY-SA.\n\nhttps://huggingface.co/Banafo/Kroko-ASR\n\nUsed unmodified, in sherpa-onnx format.');
      yield const LicenseEntryWithLineBreaks(['DPDFNet (background noise filter)'],
          'Speech enhancement model by Ceva (https://github.com/ceva-ip/DPDFNet), licensed under the Apache License 2.0 (https://www.apache.org/licenses/LICENSE-2.0).\n\nUsed unmodified, in sherpa-onnx format.');
      yield const LicenseEntryWithLineBreaks(['Wiktionary (word meanings)'],
          'Short meanings of common words come from the English Wiktionary (https://en.wiktionary.org), extracted by https://kaikki.org, shortened, and licensed under CC BY-SA 4.0.\n\nThe word list comes from https://github.com/hermitdave/FrequencyWords, licensed under CC BY-SA 4.0.');
    });
