import 'dart:math';
import 'dart:typed_data';

const sampleRate = 16000;

/// 16-bit little-endian mono PCM to -1..1.
Float32List samplesFromPcm16(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  return Float32List.fromList([for (var i = 0; i + 1 < bytes.length; i += 2) data.getInt16(i, Endian.little) / 32768]);
}

Uint8List wavFromPcm16(Uint8List pcm) {
  final h = ByteData(44);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      h.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  h.setUint32(4, 36 + pcm.length, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  h.setUint32(16, 16, Endian.little);
  h.setUint16(20, 1, Endian.little); // PCM
  h.setUint16(22, 1, Endian.little); // mono
  h.setUint32(24, sampleRate, Endian.little);
  h.setUint32(28, sampleRate * 2, Endian.little);
  h.setUint16(32, 2, Endian.little);
  h.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  h.setUint32(40, pcm.length, Endian.little);
  return Uint8List.fromList([...h.buffer.asUint8List(), ...pcm]);
}

/// Decides when the speaker has finished, from loudness alone.
class SilenceDetector {
  double rms = 0;
  double _floor = .01, _peak = 0;
  int _total = 0, _quiet = 0, _loud = 0;

  bool get spoke => _loud >= sampleRate ~/ 5;

  /// Nothing but digital zero: the microphone is not connected.
  bool get silentInput => _peak < .0005;

  /// True once recording should stop: a pause after speech, no speech at all, or too long.
  bool add(Float32List samples) {
    if (samples.isEmpty) return false;
    var sum = 0.0;
    for (final s in samples) {
      sum += s * s;
      _peak = max(_peak, s.abs());
    }
    rms = sqrt(sum / samples.length);
    _total += samples.length;
    if (rms > max(_floor * 3, .015)) {
      _loud += samples.length;
      _quiet = 0;
    } else {
      _quiet += samples.length;
      _floor = _floor * .9 + min(rms, .03) * .1;
    }
    if (spoke && _quiet >= sampleRate * 1.3) return true;
    if (!spoke && _total >= sampleRate * 6) return true;
    return _total >= sampleRate * 12;
  }
}
