import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:portulingo_server/src/app.dart';
import 'package:portulingo_server/src/db.dart';
import 'package:portulingo_server/src/jwt.dart';
import 'package:shelf/shelf.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

late AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey> kp, other;
late Database db;
late Handler app;
var clock = DateTime.utc(2026, 12, 16, 12);
var fetches = 0;
var jwkKid = 'k1';
var maxAge = const Duration(hours: 1);
var ip = 0;

AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey> genKey() {
  final g = RSAKeyGenerator()
    ..init(ParametersWithRandom(
        RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64),
        FortunaRandom()..seed(KeyParameter(Uint8List.fromList(List.generate(32, (i) => i + ip++))))));
  return g.generateKeyPair();
}

String b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
String b64Int(BigInt n) {
  var h = n.toRadixString(16);
  if (h.length.isOdd) h = '0$h';
  return b64([for (var i = 0; i < h.length; i += 2) int.parse(h.substring(i, i + 2), radix: 16)]);
}

String sign(Map<String, dynamic> claims,
    {String alg = 'RS256', String kid = 'k1', AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>? key}) {
  final head = b64(utf8.encode(jsonEncode({'alg': alg, 'kid': kid})));
  final pay = b64(utf8.encode(jsonEncode(claims)));
  if (alg == 'none') return '$head.$pay.';
  final s = RSASigner(SHA256Digest(), '0609608648016503040201')
    ..init(true, PrivateKeyParameter<RSAPrivateKey>((key ?? kp).privateKey));
  return '$head.$pay.${b64(s.generateSignature(Uint8List.fromList(utf8.encode('$head.$pay'))).bytes)}';
}

Map<String, dynamic> claims(String prov, String sub,
    {String? email, Object? verified = true, int? exp, String? aud, String? iss, String? name}) {
  final g = prov == 'google';
  return {
    'iss': iss ?? (g ? 'https://accounts.google.com' : 'https://appleid.apple.com'),
    'aud': aud ?? (g ? 'gid.apps.googleusercontent.com' : 'pt.portulingo.svc'),
    'sub': sub,
    'exp': exp ?? clock.millisecondsSinceEpoch ~/ 1000 + 600,
    if (email != null) 'email': email,
    'email_verified': verified,
    if (name != null) 'name': name,
  };
}

Future<Response> call(String method, String path, {Object? body, String? token, String? form}) =>
    Future.value(app(Request(method, Uri.parse('http://x$path'),
        body: form ?? (body == null ? null : jsonEncode(body)),
        headers: {
          if (body != null) 'content-type': 'application/json',
          if (form != null) 'content-type': 'application/x-www-form-urlencoded',
          if (token != null) 'authorization': 'Bearer $token',
          'x-forwarded-for': '10.1.0.${ip++}',
        })));

Future<Map<String, dynamic>> js(Response r) async =>
    jsonDecode(await r.readAsString()) as Map<String, dynamic>;

Future<Response> google(String tok, {String? name}) =>
    call('POST', '/v1/auth/google', body: {'idToken': tok, if (name != null) 'displayName': name});
Future<Response> apple(String tok) =>
    call('POST', '/v1/auth/apple', body: {'identityToken': tok});

SocialConfig fullCfg() => SocialConfig.fromEnv({
      'GOOGLE_CLIENT_ID': 'gid.apps.googleusercontent.com',
      'GOOGLE_EXTRA_AUDIENCES': 'android.apps.googleusercontent.com, ',
      'APPLE_SERVICE_ID': 'pt.portulingo.svc',
      'APPLE_TEAM_ID': 'T',
      'APPLE_KEY_ID': 'K',
      'APPLE_PRIVATE_KEY': 'pem',
      'PUBLIC_URL': 'https://api.example.com/',
    });

void build(SocialConfig cfg) {
  db = openDb(':memory:');
  clock = DateTime.utc(2026, 12, 16, 12);
  fetches = 0;
  app = buildHandler(
    db: db,
    now: () => clock,
    iterations: 1000,
    trustProxy: true,
    social: cfg,
    fetchJwks: (url) async {
      fetches++;
      final pk = kp.publicKey;
      return Jwks([
        {'kty': 'RSA', 'kid': jwkKid, 'alg': 'RS256', 'n': b64Int(pk.modulus!), 'e': b64Int(pk.publicExponent!)}
      ], maxAge);
    },
  );
}

void main() {
  setUpAll(() {
    kp = genKey();
    other = genKey();
  });
  setUp(() {
    jwkKid = 'k1';
    build(fullCfg());
  });

  test('providers endpoint', () async {
    var j = await js(await call('GET', '/v1/auth/providers'));
    expect(j['google'], {'clientId': 'gid.apps.googleusercontent.com'});
    expect(j['apple'], {
      'serviceId': 'pt.portulingo.svc',
      'redirectUri': 'https://api.example.com/v1/auth/apple/callback'
    });
    build(SocialConfig.fromEnv({'GOOGLE_CLIENT_ID': 'g', 'APPLE_SERVICE_ID': 's'}));
    j = await js(await call('GET', '/v1/auth/providers'));
    expect(j['apple'], isNull);
    expect(j['google'], isNotNull);
  });

  test('not configured -> 404', () async {
    build(SocialConfig());
    expect((await google(sign(claims('google', 's', email: 'a@x.pt')))).statusCode, 404);
    expect((await apple('x')).statusCode, 404);
  });

  test('google: create, then same sub signs in again', () async {
    final t = sign(claims('google', 'g1', email: 'Ana@X.pt', name: 'Ana Silva'));
    final r = await google(t);
    expect(r.statusCode, 200);
    final j = await js(r);
    expect(j['created'], true);
    expect(j['user']['email'], 'ana@x.pt');
    expect(j['user']['displayName'], 'Ana Silva');
    expect(j['user']['avatar'], '🙂');
    expect(j['user']['hasPassword'], false);
    expect(j['user']['providers'], ['google']);
    final me = await call('GET', '/v1/me', token: j['token'] as String);
    expect(me.statusCode, 200);
    final j2 = await js(await google(t));
    expect(j2['created'], false);
    expect(j2['user']['id'], j['user']['id']);
    // extra audience accepted, body displayName wins, key cached
    final x = await js(await google(
        sign(claims('google', 'g2', email: 'b@x.pt', aud: 'android.apps.googleusercontent.com')),
        name: 'Bia'));
    expect(x['user']['displayName'], 'Bia');
    expect(fetches, 1);
  });

  test('link by verified email clears password and revokes sessions', () async {
    final reg = await js(await call('POST', '/v1/auth/register',
        body: {'email': 'ana@x.pt', 'password': 'password1', 'displayName': 'Ana'}));
    final old = reg['token'] as String;
    final j = await js(await google(sign(claims('google', 'g9', email: 'ana@x.pt'))));
    expect(j['created'], false);
    expect(j['user']['id'], reg['user']['id']);
    expect(j['user']['hasPassword'], false);
    expect(j['user']['providers'], ['google']);
    expect((await call('GET', '/v1/me', token: old)).statusCode, 401);
    expect((await call('GET', '/v1/me', token: j['token'] as String)).statusCode, 200);
    final l = await call('POST', '/v1/auth/login', body: {'email': 'ana@x.pt', 'password': 'password1'});
    expect(l.statusCode, 401);
    expect((await js(l))['message'], 'Invalid email or password.');
  });

  test('unverified email does not link or create', () async {
    await call('POST', '/v1/auth/register',
        body: {'email': 'ana@x.pt', 'password': 'password1', 'displayName': 'Ana'});
    for (final v in [false, null, 'false']) {
      final r = await google(sign(claims('google', 'g5', email: 'ana@x.pt', verified: v)));
      expect(r.statusCode, 401);
    }
    final l = await call('POST', '/v1/auth/login', body: {'email': 'ana@x.pt', 'password': 'password1'});
    expect(l.statusCode, 200);
    expect(db.select('SELECT * FROM identities'), isEmpty);
  });

  test('invalid tokens -> 401', () async {
    final good = claims('google', 'g1', email: 'a@x.pt');
    final past = clock.millisecondsSinceEpoch ~/ 1000 - 120;
    final bad = {
      'aud': sign({...good, 'aud': 'someone-else'}),
      'iss': sign({...good, 'iss': 'https://evil.example'}),
      'expired': sign({...good, 'exp': past}),
      'sig': sign(good, key: other),
      'none': sign(good, alg: 'none'),
      'hs256': sign(good, alg: 'HS256'),
      'kid': sign(good, kid: 'unknown'),
      'garbage': 'a.b.c',
      'two parts': 'a.b',
    };
    for (final e in bad.entries) {
      expect((await google(e.value)).statusCode, 401, reason: e.key);
    }
    // within the 60 s skew still fine
    expect((await google(sign({...good, 'exp': clock.millisecondsSinceEpoch ~/ 1000 - 30}))).statusCode, 200);
    // an Apple token is not valid on the Google route (iss/aud differ)
    expect((await google(sign(claims('apple', 's', email: 'z@x.pt')))).statusCode, 401);
  });

  test('jwks cache: max-age respected, unknown kid refetches once', () async {
    final t = sign(claims('google', 'g1', email: 'a@x.pt'));
    await google(t);
    await google(t);
    expect(fetches, 1);
    clock = clock.add(const Duration(hours: 2));
    await google(sign(claims('google', 'g1', email: 'a@x.pt')));
    expect(fetches, 2);
    jwkKid = 'k2'; // rotation: provider now publishes k2
    expect((await google(sign(claims('google', 'g1', email: 'a@x.pt'), kid: 'k2'))).statusCode, 200);
    expect(fetches, 3);
    expect((await google(sign(claims('google', 'g1', email: 'a@x.pt'), kid: 'nope'))).statusCode, 401);
    expect(fetches, 4); // exactly one refetch for the unknown kid
  });

  test('apple: create, relay email as string true, link', () async {
    final j = await js(await apple(sign(claims('apple', 'a1', email: 'xyz@privaterelay.appleid.com', verified: 'true'))));
    expect(j['created'], true);
    expect(j['user']['providers'], ['apple']);
    expect(j['user']['displayName'], 'xyz');
    expect((await js(await apple(sign(claims('apple', 'a1'))))).containsKey('token'), true);
    expect((await apple(sign(claims('apple', 'a2', email: 'q@x.pt', aud: 'other')))).statusCode, 401);
    // same verified email via Google links to the Apple-created account
    final g = await js(await google(sign(claims('google', 'g7', email: 'xyz@privaterelay.appleid.com'))));
    expect(g['created'], false);
    expect(g['user']['providers'], ['apple', 'google']);
  });

  test('apple callback redirect', () async {
    final r = await call('POST', '/v1/auth/apple/callback', form: 'code=c%2F1&state=s&id_token=a.b-c');
    expect(r.statusCode, 303);
    expect(r.headers['location'],
        'intent://callback?code=c%2F1&state=s&id_token=a.b-c#Intent;package=pt.portulingo.portulingo;scheme=signinwithapple;end');
    expect((await call('POST', '/v1/auth/apple/callback', form: 'a=b#Intent;x')).statusCode, 400);
  });

  test('password-less: set password, change, delete', () async {
    final tok = (await js(await google(sign(claims('google', 'g1', email: 'a@x.pt')))))['token'] as String;
    // delete needs confirm
    expect((await call('DELETE', '/v1/me', body: {}, token: tok)).statusCode, 400);
    expect((await call('DELETE', '/v1/me', body: {'confirm': 'nope'}, token: tok)).statusCode, 400);
    // set first password without currentPassword
    final r = await call('POST', '/v1/me/password', body: {'newPassword': 'password2'}, token: tok);
    expect(r.statusCode, 200);
    final t2 = (await js(r))['token'] as String;
    expect((await call('GET', '/v1/me', token: tok)).statusCode, 401);
    final me = (await js(await call('GET', '/v1/me', token: t2)))['user'];
    expect(me['hasPassword'], true);
    expect(me['providers'], ['password', 'google']);
    expect((await call('POST', '/v1/auth/login', body: {'email': 'a@x.pt', 'password': 'password2'})).statusCode, 200);
    // now it has a password, so currentPassword is required
    expect((await call('POST', '/v1/me/password', body: {'newPassword': 'password3'}, token: t2)).statusCode, 400);
    expect((await call('DELETE', '/v1/me', body: {'confirm': 'DELETE'}, token: t2)).statusCode, 400);
  });

  test('password-less delete with confirm', () async {
    final tok = (await js(await google(sign(claims('google', 'g1', email: 'a@x.pt')))))['token'] as String;
    expect((await call('DELETE', '/v1/me', body: {'confirm': 'DELETE'}, token: tok)).statusCode, 204);
    expect(db.select('SELECT * FROM users'), isEmpty);
    expect(db.select('SELECT * FROM identities'), isEmpty);
  });

  test('fly: Fly-Client-IP used for rate limit, X-Forwarded-For ignored', () async {
    app = buildHandler(db: db, now: () => clock, iterations: 1000, flyProxy: true);
    Future<int> hit(String xff) async => (await app(Request('POST', Uri.parse('http://x/v1/auth/login'),
            body: '{"email":"a@x.pt","password":"password1"}',
            headers: {'content-type': 'application/json', 'fly-client-ip': '1.2.3.4', 'x-forwarded-for': xff})))
        .statusCode;
    for (var i = 0; i < 10; i++) {
      await hit('9.9.9.$i');
    }
    expect(await hit('8.8.8.8'), 429);
  });

  test('migration v1 -> v2 keeps data', () async {
    final dir = Directory.systemTemp.createTempSync('pl');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = '${dir.path}/t.db';
    final v1 = openDb(path, maxVersion: 1);
    final salt = Uint8List(16), hash = Uint8List(32);
    v1.execute("INSERT INTO users (id,email,display_name,avatar,created_at,pw_algo,pw_iter,pw_salt,pw_hash,tier) "
        "VALUES ('u1','a@x.pt','Ana','🐓','2026-01-01T00:00:00Z','pbkdf2-sha256',1000,?,?,3)", [salt, hash]);
    v1.execute("INSERT INTO sessions VALUES ('h','u1',1,99999999999999)");
    v1.execute("INSERT INTO progress VALUES ('u1','{}','t')");
    v1.execute("INSERT INTO league_xp VALUES ('u1','w',5)");
    v1.dispose();
    final v2 = openDb(path);
    expect(v2.select('PRAGMA user_version').first.values.first, 2);
    expect(v2.select('SELECT tier, pw_iter FROM users').first.values, [3, 1000]);
    for (final t in ['sessions', 'progress', 'league_xp']) {
      expect(v2.select('SELECT * FROM $t'), hasLength(1), reason: t);
    }
    v2.execute("INSERT INTO users (id,email,display_name,avatar,created_at) VALUES ('u2','b@x.pt','Bo','x','t')");
    v2.execute("DELETE FROM users WHERE id='u1'"); // cascade still works
    expect(v2.select('SELECT * FROM sessions'), isEmpty);
    expect(v2.select('PRAGMA foreign_keys').first.values.first, 1);
    v2.dispose();
  });
}
