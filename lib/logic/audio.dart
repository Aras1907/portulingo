import 'dart:math';
import 'dart:typed_data';

const sampleRate = 16000;

/// 16-bit little-endian mono PCM to -1..1.
Float32List samplesFromPcm16(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  return Float32List.fromList([for (var i = 0; i + 1 < bytes.length; i += 2) data.getInt16(i, Endian.little) / 32768]);
}

/// Stereo 16-bit PCM to mono, taking the channel that hears better. Adding the two would cancel parts of the
/// voice, because the microphones sit apart.
Uint8List louderChannel(Uint8List stereo) {
  final n = stereo.length ~/ 4;
  final data = ByteData.sublistView(stereo);
  var left = 0, right = 0;
  for (var i = 0; i < n; i++) {
    final l = data.getInt16(i * 4, Endian.little), r = data.getInt16(i * 4 + 2, Endian.little);
    left += l * l;
    right += r * r;
  }
  final from = right > left ? 2 : 0;
  final out = Uint8List(n * 2);
  for (var i = 0; i < n; i++) {
    out[i * 2] = stereo[i * 4 + from];
    out[i * 2 + 1] = stereo[i * 4 + from + 1];
  }
  return out;
}

/// Turns a quiet recording up to a normal level, at most [maxGain] times. Loud ones stay as they are.
Uint8List boosted(Uint8List pcm, {double maxGain = 30}) {
  final data = ByteData.sublistView(pcm);
  final n = pcm.length ~/ 2;
  if (n == 0) return pcm;
  final levels = [for (var i = 0; i < n; i++) data.getInt16(i * 2, Endian.little).abs()]..sort();
  final peak = levels[(n - 1) * 999 ~/ 1000]; // ignores a few clicks
  if (peak == 0) return pcm;
  final gain = min(maxGain, .7 * 32767 / peak);
  if (gain <= 1) return pcm;
  final out = ByteData(n * 2);
  for (var i = 0; i < n; i++) {
    out.setInt16(i * 2, (data.getInt16(i * 2, Endian.little) * gain).round().clamp(-32768, 32767), Endian.little);
  }
  return out.buffer.asUint8List();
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
  double? _floor; // the loudness of the room, learnt from the first sound and every pause
  double _peak = 0;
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
    var floor = _floor ?? min(rms, .008);
    // Speech from arm's length can be very quiet, so it only has to stand out from the room.
    if (rms > max(floor * 2, .004)) {
      _loud += samples.length;
      _quiet = 0;
    } else {
      _quiet += samples.length;
      // falls quickly to a quieter room, rises slowly so that soft speech is not mistaken for noise
      floor = rms < floor ? rms : floor * .95 + rms * .05;
    }
    if (rms > 0) _floor = floor;
    if (spoke && _quiet >= sampleRate * 1.3) return true;
    if (!spoke && _total >= sampleRate * 6) return true;
    return _total >= sampleRate * 12;
  }
}

/// How many ways [hearing] can prepare the same recording.
const hearings = 3;

/// The recording for listen number [n]. The model hears short sentences better with several listens, each
/// placed differently in its 1.3 s chunks and the last one slower. The silence after the speech keeps the last word.
Float32List hearing(Float32List samples, int n) {
  final speech = n == 2 ? slower(samples) : samples;
  final lead = n == 0 ? sampleRate * 8 ~/ 10 : sampleRate * 3 ~/ 10;
  return Float32List(lead + speech.length + sampleRate * 2)..setAll(lead, speech);
}

/// [samples] stretched to 115% of its length.
Float32List slower(Float32List samples) {
  if (samples.isEmpty) return samples;
  final out = Float32List(samples.length * 115 ~/ 100);
  for (var i = 0; i < out.length; i++) {
    final at = i / 1.15, j = at.floor();
    final a = samples[j], b = samples[min(j + 1, samples.length - 1)];
    out[i] = a + (b - a) * (at - j);
  }
  return out;
}
