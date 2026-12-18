import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Keys (JWK objects) plus how long the provider allows caching them.
class Jwks {
  Jwks(this.keys, this.maxAge);
  final List<Map<String, dynamic>> keys;
  final Duration maxAge;
}

typedef JwksFetcher = Future<Jwks> Function(Uri url);

/// Production fetcher: HTTPS GET, honours Cache-Control max-age (default 1 h).
Future<Jwks> httpJwksFetcher(Uri url) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final res = await (await c.getUrl(url)).close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw HttpException('jwks ${res.statusCode}');
    final text = await utf8.decodeStream(res);
    final cc = res.headers.value('cache-control') ?? '';
    final m = RegExp(r'max-age=(\d+)').firstMatch(cc);
    final keys = (jsonDecode(text)['keys'] as List).cast<Map<String, dynamic>>();
    return Jwks(keys, Duration(seconds: m == null ? 3600 : int.parse(m.group(1)!)));
  } finally {
    c.close(force: true);
  }
}

/// Which providers are enabled; each is null unless all its env vars are set.
class SocialConfig {
  SocialConfig({
    this.googleAudiences = const [],
    this.appleServiceId,
    this.redirectUri,
    this.googleClientId,
  });

  factory SocialConfig.fromEnv(Map<String, String> e) {
    String? v(String k) => (e[k] ?? '').trim().isEmpty ? null : e[k]!.trim();
    final g = v('GOOGLE_CLIENT_ID');
    final extra = (v('GOOGLE_EXTRA_AUDIENCES') ?? '')
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    final apple = ['APPLE_SERVICE_ID', 'APPLE_TEAM_ID', 'APPLE_KEY_ID', 'APPLE_PRIVATE_KEY', 'PUBLIC_URL']
        .every((k) => v(k) != null);
    return SocialConfig(
      googleClientId: g,
      googleAudiences: g == null ? [] : [g, ...extra],
      appleServiceId: apple ? v('APPLE_SERVICE_ID') : null,
      redirectUri: apple ? '${v('PUBLIC_URL')!.replaceAll(RegExp(r'/+$'), '')}/v1/auth/apple/callback' : null,
    );
  }

  final String? googleClientId, appleServiceId, redirectUri;
  final List<String> googleAudiences;
  bool get google => googleClientId != null;
  bool get apple => appleServiceId != null;
}

Uint8List _b64(String s) => base64Url.decode(base64Url.normalize(s));

/// Verifies RS256 JWTs against a cached JWKS. Returns the claims, or null if
/// anything is wrong (the caller maps null to 401).
class JwtVerifier {
  JwtVerifier(this.fetch, this.now);
  final JwksFetcher fetch;
  final DateTime Function() now;
  final _cache = <String, (List<Map<String, dynamic>>, DateTime)>{};

  Future<Map<String, dynamic>?> verify(
    String token, {
    required Uri jwksUrl,
    required Set<String> issuers,
    required List<String> audiences,
  }) async {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final header = jsonDecode(utf8.decode(_b64(parts[0])));
      if (header is! Map || header['alg'] != 'RS256' || header['kid'] is! String) return null;
      final jwk = await _key(jwksUrl, header['kid'] as String);
      if (jwk == null || jwk['kty'] != 'RSA') return null;
      final signer = RSASigner(SHA256Digest(), '0609608648016503040201')
        ..init(false, PublicKeyParameter<RSAPublicKey>(RSAPublicKey(
            _big(jwk['n'] as String), _big(jwk['e'] as String))));
      final ok = signer.verifySignature(
          Uint8List.fromList(utf8.encode('${parts[0]}.${parts[1]}')),
          RSASignature(_b64(parts[2])));
      if (!ok) return null;
      final c = jsonDecode(utf8.decode(_b64(parts[1])));
      if (c is! Map<String, dynamic>) return null;
      final aud = c['aud'];
      final auds = aud is String ? [aud] : aud is List ? aud : const [];
      final exp = c['exp'];
      if (!issuers.contains(c['iss']) ||
          !auds.any(audiences.contains) ||
          exp is! num ||
          exp * 1000 <= now().millisecondsSinceEpoch - 60000 ||
          c['sub'] is! String ||
          (c['sub'] as String).isEmpty) {
        return null;
      }
      return c;
    } catch (_) {
      return null; // malformed token, bad base64, fetch failure: all "invalid"
    }
  }

  BigInt _big(String s) => _b64(s).fold(BigInt.zero, (a, b) => (a << 8) | BigInt.from(b));

  Future<Map<String, dynamic>?> _key(Uri url, String kid) async {
    Map<String, dynamic>? find(List<Map<String, dynamic>> ks) {
      for (final k in ks) {
        if (k['kid'] == kid) return k;
      }
      return null;
    }

    final u = url.toString();
    final hit = _cache[u];
    if (hit != null && hit.$2.isAfter(now())) {
      final k = find(hit.$1);
      if (k != null) return k;
    }
    // Missing/expired/unknown kid: refetch once (keys rotate).
    final j = await fetch(url);
    _cache[u] = (j.keys, now().add(j.maxAge));
    return find(j.keys);
  }
}
