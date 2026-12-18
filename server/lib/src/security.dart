import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

final _rng = Random.secure();

Uint8List randomBytes(int n) =>
    Uint8List.fromList(List.generate(n, (_) => _rng.nextInt(256)));

String newToken() => base64Url.encode(randomBytes(32)).replaceAll('=', '');

String sha256Hex(String s) => sha256.convert(utf8.encode(s)).toString();

Uint8List _pbkdf2(String password, Uint8List salt, int iterations) {
  final hmac = Hmac(sha256, utf8.encode(password));
  var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final t = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < t.length; j++) {
      t[j] ^= u[j];
    }
  }
  return t;
}

/// PBKDF2-HMAC-SHA256 in a separate isolate so requests are not blocked.
Future<Uint8List> pbkdf2(String password, Uint8List salt, int iterations) =>
    Isolate.run(() => _pbkdf2(password, salt, iterations));

bool constantTimeEquals(List<int> a, List<int> b) {
  var diff = a.length ^ b.length;
  for (var i = 0; i < a.length && i < b.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// Sliding-window in-memory rate limiter.
class RateLimiter {
  RateLimiter(this.now);
  final DateTime Function() now;
  final _hits = <String, List<int>>{};

  List<int> _live(String key, Duration window) {
    final cutoff = now().millisecondsSinceEpoch - window.inMilliseconds;
    final l = _hits[key];
    if (l == null) return const [];
    l.removeWhere((t) => t <= cutoff);
    if (l.isEmpty) _hits.remove(key);
    return l;
  }

  /// Seconds to wait if [key] already has [max] events in [window], else 0.
  int check(String key, int max, Duration window) {
    final l = _live(key, window);
    if (l.length < max) return 0;
    final wait = l.first + window.inMilliseconds - now().millisecondsSinceEpoch;
    return max1((wait / 1000).ceil());
  }

  void add(String key, Duration window) {
    if (_hits.length > 20000) {
      for (final k in _hits.keys.toList()) {
        _live(k, window);
      }
    }
    (_hits[key] ??= []).add(now().millisecondsSinceEpoch);
  }

  void clear(String key) => _hits.remove(key);
}

int max1(int v) => v < 1 ? 1 : v;
