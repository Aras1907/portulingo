import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/sfx.dart';

void main() {
  test('sound effects are valid, soft and click-free', () {
    final files = {for (final f in Directory('assets/sfx').listSync().whereType<File>()) f.uri.pathSegments.last.replaceAll('.wav', ''): f};
    expect(files.keys.toSet(), Sfx.names.toSet()); // nothing missing, nothing shipped unused
    final loudest = <String, double>{};
    files.forEach((name, file) {
      final bytes = file.readAsBytesSync(), b = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF', reason: name);
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE', reason: name);
      expect(b.getUint16(22, Endian.little), 1, reason: name);
      expect(b.getUint32(24, Endian.little), 44100, reason: name);
      expect(b.getUint16(34, Endian.little), 16, reason: name);
      final n = b.getUint32(40, Endian.little) ~/ 2;
      expect(bytes.length, 44 + n * 2, reason: name);
      double s(int i) => b.getInt16(44 + i * 2, Endian.little) / 32768;
      var peak = 0.0;
      for (var i = 0; i < n; i++) {
        if (s(i).abs() > peak) peak = s(i).abs();
      }
      loudest[name] = peak;
      expect(peak, inInclusiveRange(0.05, 0.5), reason: name);
      for (var i = 0; i < 40; i++) {
        expect(s(i).abs(), lessThan(0.02), reason: '$name start');
        expect(s(n - 1 - i).abs(), lessThan(0.02), reason: '$name end');
      }
      expect(n / 44100, inInclusiveRange(0.05, 2.5), reason: name);
    });
    // Taps are the quietest, and a mistake never sounds louder than a right answer.
    expect(loudest['tap'], lessThan(loudest['wrong']!));
    expect(loudest['wrong'], lessThan(loudest['correct']!));
  });
}
