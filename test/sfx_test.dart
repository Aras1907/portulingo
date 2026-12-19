import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/sfx.dart';

void main() {
  test('sound effects are valid, soft and click-free', () {
    final all = Sfx.buildAll();
    expect(all.keys, containsAll(['correct', 'wrong', 'lesson', 'tap', 'match', 'levelUp', 'streak', 'achievement', 'combo0', 'combo7']));
    all.forEach((name, bytes) {
      final b = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF', reason: name);
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE', reason: name);
      expect(b.getUint16(20, Endian.little), 1, reason: name);
      expect(b.getUint32(24, Endian.little), 44100, reason: name);
      expect(b.getUint16(34, Endian.little), 16, reason: name);
      final n = b.getUint32(40, Endian.little) ~/ 2;
      expect(bytes.length, 44 + n * 2, reason: name);
      double s(int i) => b.getInt16(44 + i * 2, Endian.little) / 32768;
      var peak = 0.0;
      for (var i = 0; i < n; i++) {
        if (s(i).abs() > peak) peak = s(i).abs();
      }
      expect(peak, lessThanOrEqualTo(0.6), reason: name);
      expect(peak, greaterThan(0.05), reason: name);
      final k = (0.002 * 44100).round();
      for (var i = 0; i < k; i++) {
        expect(s(i).abs(), lessThan(0.05), reason: '$name start');
        expect(s(n - 1 - i).abs(), lessThan(0.05), reason: '$name end');
      }
      final secs = n / 44100;
      expect(secs, inInclusiveRange(0.03, 1.5), reason: name);
      if (name == 'achievement') expect(secs, greaterThan(0.8));
      if (name == 'correct') expect(secs, inInclusiveRange(0.3, 0.5));
    });
  });
}
