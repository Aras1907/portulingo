import 'dart:convert';

import 'package:portulingo_server/src/app.dart';
import 'package:portulingo_server/src/db.dart';
import 'package:shelf/shelf.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

late Database db;
late Handler app;
var clock = DateTime.utc(2026, 12, 16, 12); // Wednesday
var seq = 0;

void setUpApp() {
  db = openDb(':memory:');
  clock = DateTime.utc(2026, 12, 16, 12);
  app = buildHandler(db: db, now: () => clock, iterations: 1000, trustProxy: true);
}

Future<Response> call(String method, String path,
    {Object? body, String? token, Map<String, String>? headers, String? raw}) async {
  return await app(Request(method, Uri.parse('http://x$path'),
      body: raw ?? (body == null ? null : jsonEncode(body)),
      headers: {
        if (body != null || raw != null) 'content-type': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
        ...?headers,
      }));
}

Future<Map<String, dynamic>> js(Response r) async =>
    jsonDecode(await r.readAsString()) as Map<String, dynamic>;

Future<String> register([String? email, String name = 'Ana']) async {
  final r = await call('POST', '/v1/auth/register', body: {
    'email': email ?? 'u${seq++}@x.pt',
    'password': 'password1',
    'displayName': name,
  }, headers: {'x-forwarded-for': '10.0.0.${seq++}'});
  expect(r.statusCode, 201);
  return (await js(r))['token'] as String;
}

void main() {
  setUp(setUpApp);

  test('health and headers', () async {
    final r = await call('GET', '/v1/health');
    expect(r.statusCode, 200);
    expect(r.headers['x-content-type-options'], 'nosniff');
    expect((await call('GET', '/v1/nope')).statusCode, 404);
  });

  test('register, login, me, logout', () async {
    final t = await register(' Ana@X.pt ');
    final me = await js(await call('GET', '/v1/me', token: t));
    expect(me['user']['email'], 'ana@x.pt');
    expect(me['user'].containsKey('id'), isTrue);
    final l = await call('POST', '/v1/auth/login',
        body: {'email': 'ANA@x.pt', 'password': 'password1'});
    expect(l.statusCode, 200);
    final t2 = (await js(l))['token'] as String;
    expect((await call('POST', '/v1/auth/logout', token: t2)).statusCode, 204);
    expect((await call('GET', '/v1/me', token: t2)).statusCode, 401);
    expect((await call('GET', '/v1/me', token: t)).statusCode, 200);
    // only a hash is stored
    expect(db.select('SELECT token_hash FROM sessions WHERE token_hash=?', [t]), isEmpty);
  });

  test('duplicate email 409', () async {
    await register('a@x.pt');
    final r = await call('POST', '/v1/auth/register',
        body: {'email': 'A@x.pt', 'password': 'password1', 'displayName': 'Bob'});
    expect(r.statusCode, 409);
    expect((await js(r))['error'], 'email_taken');
  });

  test('bad input 400', () async {
    for (final b in [
      {'email': 'nope', 'password': 'password1', 'displayName': 'Ana'},
      {'email': 'a@x.pt', 'password': 'short', 'displayName': 'Ana'},
      {'email': 'a@x.pt', 'password': 'password1', 'displayName': 'A'},
      {'email': 'a@x.pt', 'password': 'password1', 'displayName': '<b>hi</b>'},
      {'email': 5, 'password': 'password1', 'displayName': 'Ana'},
    ]) {
      expect((await call('POST', '/v1/auth/register', body: b)).statusCode, 400);
    }
    expect((await call('POST', '/v1/auth/register', raw: '{bad')).statusCode, 400);
    expect((await call('POST', '/v1/auth/register', raw: '[]')).statusCode, 400);
    final noCt = await app(Request('POST', Uri.parse('http://x/v1/auth/register'),
        body: '{}'));
    expect(noCt.statusCode, 400);
    final t = await register('b@x.pt', 'José Álvaro');
    expect((await call('PATCH', '/v1/me', token: t, body: {'avatar': 'x' * 9})).statusCode, 400);
    final p = await call('PATCH', '/v1/me', token: t, body: {'avatar': '🐓'});
    expect((await js(p))['user']['avatar'], '🐓');
  });

  test('wrong password and unknown email look the same', () async {
    await register('a@x.pt');
    final a = await call('POST', '/v1/auth/login',
        body: {'email': 'a@x.pt', 'password': 'wrongwrong'});
    final b = await call('POST', '/v1/auth/login',
        body: {'email': 'zz@x.pt', 'password': 'wrongwrong'});
    expect(a.statusCode, 401);
    expect(await a.readAsString(), await b.readAsString());
  });

  test('rate limits', () async {
    await register('a@x.pt');
    // failed logins per email: 5 then 429 even with correct password
    for (var i = 0; i < 5; i++) {
      await call('POST', '/v1/auth/login',
          body: {'email': 'a@x.pt', 'password': 'wrongwrong'},
          headers: {});
      if (i == 3) clock = clock.add(const Duration(seconds: 1));
    }
    final r = await call('POST', '/v1/auth/login',
        body: {'email': 'a@x.pt', 'password': 'password1'});
    expect(r.statusCode, 429);
    expect(int.parse(r.headers['retry-after']!), greaterThan(0));
    clock = clock.add(const Duration(minutes: 16));
    expect((await call('POST', '/v1/auth/login',
                body: {'email': 'a@x.pt', 'password': 'password1'}))
            .statusCode,
        200);
  });

  test('auth endpoints limited per IP', () async {
    var last = 0;
    for (var i = 0; i < 12; i++) {
      last = (await call('POST', '/v1/auth/login',
              body: {'email': 'q$i@x.pt', 'password': 'wrongwrong'}))
          .statusCode;
    }
    expect(last, 429);
  });

  test('per-token limit', () async {
    final t = await register();
    var last = 0;
    for (var i = 0; i < 121; i++) {
      last = (await call('GET', '/v1/me', token: t)).statusCode;
    }
    expect(last, 429);
  });

  test('password change revokes sessions', () async {
    final t = await register('a@x.pt');
    final t2 = (await js(await call('POST', '/v1/auth/login',
        body: {'email': 'a@x.pt', 'password': 'password1'})))['token'] as String;
    final bad = await call('POST', '/v1/me/password',
        token: t, body: {'currentPassword': 'nopenope1', 'newPassword': 'newpassword'});
    expect(bad.statusCode, 403);
    final r = await call('POST', '/v1/me/password',
        token: t, body: {'currentPassword': 'password1', 'newPassword': 'newpassword'});
    expect(r.statusCode, 200);
    final nt = (await js(r))['token'] as String;
    expect((await call('GET', '/v1/me', token: t)).statusCode, 401);
    expect((await call('GET', '/v1/me', token: t2)).statusCode, 401);
    expect((await call('GET', '/v1/me', token: nt)).statusCode, 200);
    expect((await call('POST', '/v1/auth/login',
                body: {'email': 'a@x.pt', 'password': 'newpassword'}))
            .statusCode,
        200);
  });

  test('session expires after 30 days', () async {
    final t = await register();
    clock = clock.add(const Duration(days: 31));
    expect((await call('GET', '/v1/me', token: t)).statusCode, 401);
  });

  test('delete account removes everything', () async {
    final t = await register('a@x.pt');
    await call('PUT', '/v1/progress', token: t, body: {'data': {'a': 1}, 'totalXp': 10});
    expect((await call('DELETE', '/v1/me', token: t, body: {'password': 'bad bad bad'})).statusCode, 403);
    expect((await call('DELETE', '/v1/me', token: t, body: {'password': 'password1'})).statusCode, 204);
    for (final tbl in ['users', 'sessions', 'progress', 'league_xp']) {
      expect(db.select('SELECT * FROM $tbl'), isEmpty, reason: tbl);
    }
    expect((await call('GET', '/v1/me', token: t)).statusCode, 401);
  });

  test('progress put/get and size limits', () async {
    final t = await register();
    var g = await js(await call('GET', '/v1/progress', token: t));
    expect(g['data'], isNull);
    final p = await call('PUT', '/v1/progress',
        token: t, body: {'data': {'lessons': [1, 2]}, 'totalXp': 5});
    expect(p.statusCode, 200);
    g = await js(await call('GET', '/v1/progress', token: t));
    expect(g['data'], {'lessons': [1, 2]});
    expect(g['updatedAt'], isNotNull);
    final big = {'data': {'x': 'a' * (257 * 1024)}, 'totalXp': 5};
    expect((await call('PUT', '/v1/progress', token: t, body: big)).statusCode, 413);
    final huge = {'data': {'x': 'a' * (310 * 1024)}, 'totalXp': 5};
    expect((await call('PUT', '/v1/progress', token: t, body: huge)).statusCode, 413);
    expect((await call('PUT', '/v1/progress', token: t, body: {'data': {}, 'totalXp': -1})).statusCode, 400);
    expect((await call('PUT', '/v1/progress', token: t, body: {'data': [], 'totalXp': 1})).statusCode, 400);
    expect((await call('GET', '/v1/progress')).statusCode, 401);
  });

  Future<void> sync(String t, int xp) async => expect(
      (await call('PUT', '/v1/progress', token: t, body: {'data': {}, 'totalXp': xp}))
          .statusCode,
      200);

  Future<Map<String, dynamic>> league(String t) async =>
      js(await call('GET', '/v1/league', token: t));

  test('weekly xp: baseline, delta, cap, no negative', () async {
    final t = await register();
    await sync(t, 500); // baseline only
    var l = await league(t);
    expect(l['rows'].single['weeklyXp'], 0);
    expect(l['weekStart'], '2026-12-14T00:00:00Z');
    expect(l['endsAt'], '2026-12-21T00:00:00Z');
    await sync(t, 540);
    await sync(t, 100); // decrease adds nothing
    await sync(t, 9000); // capped at 3000
    l = await league(t);
    expect(l['rows'].single['weeklyXp'], 3040);
  });

  test('league shows only my tier, no emails', () async {
    final a = await register('a@x.pt', 'Ana');
    final b = await register('b@x.pt', 'Bia');
    final c = await register('c@x.pt', 'Cris');
    db.execute("UPDATE users SET tier=3 WHERE email='c@x.pt'");
    for (final t in [a, b, c]) {
      await sync(t, 0);
      await sync(t, 50);
    }
    final raw = await (await call('GET', '/v1/league', token: a)).readAsString();
    expect(raw.contains('@'), isFalse);
    final l = jsonDecode(raw) as Map<String, dynamic>;
    expect((l['rows'] as List).map((r) => r['displayName']).toSet(), {'Ana', 'Bia'});
    expect(l['rows'].where((r) => r['me'] == true).length, 1);
    expect(l['lastResult'], isNull);
  });

  test('week rollover promotes, demotes and drops inactive', () async {
    final tokens = <String>[];
    // 14 players in tier 1; ranks 1..14 by xp; plus one inactive in tier 2.
    for (var i = 0; i < 14; i++) {
      tokens.add(await register('p$i@x.pt', 'Player $i'));
    }
    final idle = await register('idle@x.pt', 'Idle');
    db.execute('UPDATE users SET tier=1');
    db.execute("UPDATE users SET tier=2 WHERE email='idle@x.pt'");
    for (var i = 0; i < 14; i++) {
      await sync(tokens[i], 0);
      await sync(tokens[i], 100 + (14 - i)); // p0 highest
    }
    await league(tokens[0]); // processes nothing yet
    clock = DateTime.utc(2026, 12, 21, 0, 0, 1); // next Monday
    var l = await league(tokens[0]);
    expect(l['tier'], 2);
    expect(l['lastResult'], {'tier': 1, 'rank': 1, 'change': 'promoted'});
    expect(l['weekStart'], '2026-12-21T00:00:00Z');
    expect(l['rows'].length, 1); // new week, only me
    l = await league(tokens[6]);
    expect(l['tier'], 2); // rank 7 promoted
    expect(l['lastResult']['change'], 'promoted');
    l = await league(tokens[7]);
    expect(l['tier'], 1);
    expect(l['lastResult']['change'], 'stayed');
    l = await league(tokens[9]); // rank 10 -> bottom 5 are ranks 10..14
    expect(l['tier'], 0);
    expect(l['lastResult'], {'tier': 1, 'rank': 10, 'change': 'demoted'});
    l = await league(idle);
    expect(l['tier'], 1); // inactive dropped one tier
    expect(l['lastResult'], isNull);
  });

  test('small tier: nobody demoted', () async {
    final a = await register();
    final b = await register();
    db.execute('UPDATE users SET tier=1');
    await sync(a, 0);
    await sync(a, 20);
    await sync(b, 0);
    await sync(b, 10);
    clock = clock.add(const Duration(days: 7));
    expect((await league(b))['tier'], 2); // top 7 of 2 promoted, none demoted
  });
}
