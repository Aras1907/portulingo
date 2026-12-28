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

/// Decides when the speaker has finished, from loudness alone. It keeps learning how loud the place is, so that
/// traffic or people talking nearby do not count as the learner still speaking.
class SilenceDetector {
  static const _slot = sampleRate ~/ 10; // one level every 0.1 s
  final _levels = <double>[];
  double rms = 0;
  double _sum = 0, _peak = 0;
  int _filled = 0, _quiet = 0, _loud = 0;

  bool get spoke => _loud >= 2;

  /// Nothing but digital zero: the microphone is not connected.
  bool get silentInput => _peak < .0005;

  Iterable<double> _last(int n) => _levels.skip(max(0, _levels.length - n));

  /// The loudness of the place itself: the quietest moment of the last seconds, since speech is full of short gaps.
  double get room => _levels.length < 5 ? min(_levels.fold(.008, min), .008) : _last(30).reduce(min);

  /// Loud enough around the learner to disturb recognition.
  bool get noisy => _levels.length >= 5 && room > .01;

  /// True once recording should stop: a pause after speech, no speech at all, or too long.
  bool add(Float32List samples) {
    var done = false, sum = 0.0;
    for (final s in samples) {
      sum += s * s;
      _sum += s * s;
      _peak = max(_peak, s.abs());
      if (++_filled == _slot) {
        done = _judge(sqrt(_sum / _slot)) || done;
        _sum = 0;
        _filled = 0;
      }
    }
    if (samples.isNotEmpty) rms = sqrt(sum / samples.length);
    return done;
  }

  bool _judge(double level) {
    _levels.add(level);
    final floor = room, voice = _last(40).reduce(max);
    // Soft speech in a quiet room only has to stand out a little. In a noisy place other voices do that too, so
    // there the line lies between the place and the learner, who is nearest to the phone.
    final line = floor < .003 ? max(.004, max(floor * 2, floor + .2 * (voice - floor))) : max(floor * 1.7, floor + .3 * (voice - floor));
    // Judged again from the start each time: the first sounds only make sense once the place is known.
    _loud = _levels.where((l) => l > line).length;
    _quiet = _levels.length - 1 - _levels.lastIndexWhere((l) => l > line);
    if (_levels.length < 5) return false;
    if (spoke && _quiet >= 13) return true;
    if (!spoke && _levels.length >= 60) return true;
    return _levels.length >= 120;
  }
}

/// When to listen to the recording again with the background noise filtered out.
enum NoiseFilter { off, auto, always }

/// The listens to try, in order: which [hearing], and whether of the filtered recording. The filter also takes a
/// little of the voice away, so the plain recording is always tried too.
List<(int, bool)> listens(NoiseFilter filter, {required bool noisy}) {
  final clean = filter == NoiseFilter.always || filter == NoiseFilter.auto && noisy;
  return [for (var n = 0; n < hearings; n++) (n, clean && n == 1)];
}

/// The filtered recording with a quarter of the original mixed back in, which keeps soft sounds the filter removed.
Float32List softened(Float32List filtered, Float32List original) =>
    Float32List.fromList([for (var i = 0; i < original.length; i++) .75 * (i < filtered.length ? filtered[i] : 0) + .25 * original[i]]);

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
