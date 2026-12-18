import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:sqlite3/sqlite3.dart';

import 'jwt.dart';
import 'league.dart';
import 'security.dart';

const _maxBody = 300 * 1024, _maxProgress = 256 * 1024, _maxWeeklyGain = 3000;
const _sessionTtl = Duration(days: 30);
const _algo = 'pbkdf2-sha256';

class ApiError implements Exception {
  ApiError(this.status, this.code, this.message, {this.retryAfter});
  final int status;
  final String code, message;
  final int? retryAfter;
}

ApiError _bad(String m) => ApiError(400, 'invalid_input', m);
final _unauth = ApiError(401, 'unauthorized', 'Authentication required.');

final _emailRe = RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$');
final _nameRe = RegExp(r'^[\p{L}\p{N} ._-]{2,24}$', unicode: true);

Response _json(int status, Object? body, {Map<String, String>? headers}) =>
    Response(status,
        body: body == null ? null : jsonEncode(body),
        headers: {
          if (body != null) 'content-type': 'application/json; charset=utf-8',
          ...?headers,
        });

/// Builds the whole API. [now] and [iterations] are injectable for tests.
Handler buildHandler({
  required Database db,
  DateTime Function()? now,
  int iterations = 310000,
  bool trustProxy = false,
  bool flyProxy = false,
  SocialConfig? social,
  JwksFetcher? fetchJwks,
}) {
  final cfg = social ?? SocialConfig();
  final verifier = JwtVerifier(fetchJwks ?? httpJwksFetcher, now ?? () => DateTime.now().toUtc());
  final clock = now ?? () => DateTime.now().toUtc();
  final ipLimit = RateLimiter(clock), tokenLimit = RateLimiter(clock);
  final failLimit = RateLimiter(clock);
  const minute = Duration(minutes: 1), quarter = Duration(minutes: 15);
  // Used to equalise login timing when the email is unknown.
  final dummySalt = randomBytes(16);

  String clientIp(Request r) {
    if (flyProxy) {
      final f = r.headers['fly-client-ip'];
      if (f != null && f.trim().isNotEmpty) return f.trim();
    } else
    if (trustProxy) {
      final x = r.headers['x-forwarded-for'];
      if (x != null && x.trim().isNotEmpty) return x.split(',').last.trim();
    }
    final ci = r.context['shelf.io.connection_info'];
    return ci is HttpConnectionInfo ? ci.remoteAddress.address : 'unknown';
  }

  void limit(RateLimiter l, String key, int max, Duration w) {
    final wait = l.check(key, max, w);
    if (wait > 0) {
      throw ApiError(429, 'rate_limited', 'Too many requests. Try again later.',
          retryAfter: wait);
    }
  }

  Future<Map<String, dynamic>> body(Request r) async {
    final ct = r.headers['content-type'] ?? '';
    if (!ct.toLowerCase().startsWith('application/json')) {
      throw _bad('Content-Type must be application/json.');
    }
    final tooBig = ApiError(413, 'payload_too_large', 'Request body too large.');
    if ((r.contentLength ?? 0) > _maxBody) throw tooBig;
    final bytes = BytesBuilder(copy: false);
    await for (final c in r.read()) {
      bytes.add(c);
      if (bytes.length > _maxBody) throw tooBig;
    }
    try {
      final j = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (j is Map<String, dynamic>) return j;
    } on FormatException {
      // falls through
    }
    throw _bad('Body must be a JSON object.');
  }

  String str(Map<String, dynamic> b, String k, {int max = 1000}) {
    final v = b[k];
    if (v is! String || v.length > max) throw _bad('Invalid "$k".');
    return v;
  }

  String password(Map<String, dynamic> b, String k) {
    final v = str(b, k, max: 128);
    if (v.length < 8) throw _bad('Password must be 8-128 characters.');
    return v;
  }

  String name(Map<String, dynamic> b) {
    final v = str(b, 'displayName', max: 100).trim();
    if (!_nameRe.hasMatch(v)) {
      throw _bad('Display name: 2-24 letters, digits, spaces or . _ -');
    }
    return v;
  }

  String avatar(Map<String, dynamic> b) {
    final v = str(b, 'avatar', max: 64).trim();
    if (v.isEmpty || v.runes.length > 8 || v.runes.any((c) => c < 32 || c == 127)) {
      throw _bad('Invalid avatar.');
    }
    return v;
  }

  Map<String, dynamic> userJson(Row r) {
    final hasPw = r['pw_hash'] != null;
    final provs = db
        .select('SELECT provider FROM identities WHERE user_id=? ORDER BY provider', [r['id']])
        .map((x) => x['provider'] as String);
    return {
      'id': r['id'],
      'email': r['email'],
      'displayName': r['display_name'],
      'avatar': r['avatar'],
      'createdAt': r['created_at'],
      'hasPassword': hasPw,
      'providers': [if (hasPw) 'password', ...provs],
    };
  }

  Row userById(String id) =>
      db.select('SELECT * FROM users WHERE id=?', [id]).first;

  String issueToken(String userId) {
    final t = newToken();
    final ms = clock().millisecondsSinceEpoch;
    db.execute('INSERT INTO sessions VALUES (?,?,?,?)',
        [sha256Hex(t), userId, ms, ms + _sessionTtl.inMilliseconds]);
    return t;
  }

  Future<bool> checkPassword(Row u, String pw) async {
    if (u['pw_hash'] == null) {
      await pbkdf2(pw, dummySalt, iterations); // same timing as a real check
      return false;
    }
    final h = await pbkdf2(pw, u['pw_salt'] as Uint8List, u['pw_iter'] as int);
    return u['pw_algo'] == _algo && constantTimeEquals(h, u['pw_hash'] as Uint8List);
  }

  /// Resolves the bearer token to a user id (sliding 30-day expiry).
  String authUser(Request r, {bool wantHash = false}) {
    final h = r.headers['authorization'] ?? '';
    if (!h.startsWith('Bearer ') || h.length > 200) throw _unauth;
    final hash = sha256Hex(h.substring(7).trim());
    final ms = clock().millisecondsSinceEpoch;
    final rows = db.select(
        'SELECT user_id, expires_at FROM sessions WHERE token_hash=?', [hash]);
    if (rows.isEmpty || (rows.first['expires_at'] as int) <= ms) {
      if (rows.isNotEmpty) db.execute('DELETE FROM sessions WHERE token_hash=?', [hash]);
      throw _unauth;
    }
    limit(tokenLimit, hash, 120, minute);
    tokenLimit.add(hash, minute);
    final newExp = ms + _sessionTtl.inMilliseconds;
    if (newExp - (rows.first['expires_at'] as int) > 24 * 3600 * 1000) {
      db.execute('UPDATE sessions SET expires_at=? WHERE token_hash=?', [newExp, hash]);
    }
    return wantHash ? hash : rows.first['user_id'] as String;
  }

  Handler authed(FutureOr<Response> Function(Request, String uid) f) =>
      (r) {
        final uid = authUser(r);
        processWeeks(db, clock());
        return f(r, uid);
      };

  Handler authLimited(Handler f) => (r) {
        final ip = 'ip:${clientIp(r)}';
        limit(ipLimit, ip, 10, minute);
        ipLimit.add(ip, minute);
        return f(r);
      };

  Future<Response> register(Request r) async {
    final b = await body(r);
    final email = str(b, 'email', max: 300).trim().toLowerCase();
    if (email.length > 254 || !_emailRe.hasMatch(email)) throw _bad('Invalid email.');
    final pw = password(b, 'password');
    final dn = name(b);
    final salt = randomBytes(16);
    final hash = await pbkdf2(pw, salt, iterations);
    final id = _uuid();
    try {
      db.execute(
          'INSERT INTO users (id,email,display_name,avatar,created_at,pw_algo,pw_iter,pw_salt,pw_hash) '
          'VALUES (?,?,?,?,?,?,?,?,?)',
          [id, email, dn, '🙂', iso(clock()), _algo, iterations, salt, hash]);
    } on SqliteException catch (e) {
      if (e.extendedResultCode == 2067 || e.extendedResultCode == 1555) {
        throw ApiError(409, 'email_taken', 'That email is already registered.');
      }
      rethrow;
    }
    return _json(201, {'token': issueToken(id), 'user': userJson(userById(id))});
  }

  Future<Response> login(Request r) async {
    final b = await body(r);
    final email = str(b, 'email', max: 300).trim().toLowerCase();
    final pw = str(b, 'password', max: 128);
    final fkey = 'f:${sha256Hex(email)}';
    limit(failLimit, fkey, 5, quarter);
    final rows = db.select('SELECT * FROM users WHERE email=?', [email]);
    var ok = false;
    if (rows.isEmpty) {
      await pbkdf2(pw, dummySalt, iterations);
    } else {
      ok = await checkPassword(rows.first, pw);
    }
    if (!ok) {
      failLimit.add(fkey, quarter);
      throw ApiError(401, 'unauthorized', 'Invalid email or password.');
    }
    failLimit.clear(fkey);
    final u = rows.first;
    return _json(200, {'token': issueToken(u['id'] as String), 'user': userJson(u)});
  }

  /// Password re-check for sensitive actions, with failure throttling.
  Future<Row> reauth(String uid, String pw) async {
    final key = 'f:$uid';
    limit(failLimit, key, 5, quarter);
    final u = userById(uid);
    if (!await checkPassword(u, pw)) {
      failLimit.add(key, quarter);
      throw ApiError(403, 'wrong_password', 'Wrong password.');
    }
    failLimit.clear(key);
    return u;
  }

  Response league(String uid) {
    final u = userById(uid);
    final week = weekStartOf(clock());
    final ws = iso(week);
    final tier = u['tier'] as int;
    final rows = db.select(
        'SELECT u.id, u.display_name, u.avatar, x.xp FROM users u '
        'JOIN league_xp x ON x.user_id=u.id WHERE x.week=? AND x.xp>0 AND u.tier=? '
        'ORDER BY x.xp DESC, u.display_name, u.id LIMIT 50',
        [ws, tier]);
    var out = [
      for (final r in rows)
        {
          'displayName': r['display_name'],
          'avatar': r['avatar'],
          'weeklyXp': r['xp'],
          'me': r['id'] == uid,
        }
    ];
    if (!rows.any((r) => r['id'] == uid)) {
      final mine = db.select(
          'SELECT xp FROM league_xp WHERE user_id=? AND week=?', [uid, ws]);
      final me = {
        'displayName': u['display_name'],
        'avatar': u['avatar'],
        'weeklyXp': mine.isEmpty ? 0 : mine.first['xp'],
        'me': true,
      };
      if (out.length >= 50) out = out.sublist(0, 49);
      out = [...out, me]..sort((a, b) => (b['weeklyXp'] as int).compareTo(a['weeklyXp'] as int));
    }
    return _json(200, {
      'tier': tier,
      'weekStart': ws,
      'endsAt': iso(week.add(const Duration(days: 7))),
      'promoteTop': promoteTop,
      'demoteBottom': demoteBottom,
      'rows': out,
      'lastResult': u['last_change'] == null
          ? null
          : {
              'tier': u['last_tier'],
              'rank': u['last_rank'],
              'change': u['last_change'],
            },
    });
  }

  String cleanName(String s) {
    final t = s
        .replaceAll(RegExp(r'[^\p{L}\p{N} ._-]', unicode: true), '')
        .replaceAll(RegExp(r' +'), ' ')
        .trim();
    return String.fromCharCodes(t.runes.take(24)).trim();
  }

  /// Shared by Google and Apple once the token's signature and claims passed.
  Response socialLogin(String provider, Map<String, dynamic> c, Object? bodyName) {
    final sub = c['sub'] as String;
    final rawEmail = c['email'];
    final verified = c['email_verified'] == true || c['email_verified'] == 'true';
    final email = rawEmail is String ? rawEmail.trim().toLowerCase() : null;
    final emailOk = verified && email != null && email.length <= 254 && _emailRe.hasMatch(email);
    final found = db.select(
        'SELECT user_id FROM identities WHERE provider=? AND subject=?', [provider, sub]);
    if (found.isNotEmpty) {
      final u = userById(found.first['user_id'] as String);
      return _json(200, {'token': issueToken(u['id'] as String), 'user': userJson(u), 'created': false});
    }
    if (!emailOk) throw _unauth; // no verified email: cannot link or create
    final addIdentity = 'INSERT INTO identities VALUES (?,?,?,?,?)';
    final existing = db.select('SELECT id FROM users WHERE email=?', [email]);
    if (existing.isNotEmpty) {
      // The verified owner of the email takes over: drop any password and sessions
      // so a pre-registered attacker account cannot stay in.
      final id = existing.first['id'] as String;
      db.execute('BEGIN');
      db.execute(addIdentity, [provider, sub, id, email, iso(clock())]);
      db.execute('UPDATE users SET pw_algo=NULL,pw_iter=NULL,pw_salt=NULL,pw_hash=NULL WHERE id=?', [id]);
      db.execute('DELETE FROM sessions WHERE user_id=?', [id]);
      db.execute('COMMIT');
      return _json(200, {'token': issueToken(id), 'user': userJson(userById(id)), 'created': false});
    }
    final dn = [bodyName, c['name'], c['given_name'], email.split('@').first]
        .whereType<String>()
        .map(cleanName)
        .firstWhere(_nameRe.hasMatch, orElse: () => 'Utilizador');
    final id = _uuid();
    db.execute('BEGIN');
    db.execute(
        'INSERT INTO users (id,email,display_name,avatar,created_at) VALUES (?,?,?,?,?)',
        [id, email, dn, '🙂', iso(clock())]);
    db.execute(addIdentity, [provider, sub, id, email, iso(clock())]);
    db.execute('COMMIT');
    return _json(200, {'token': issueToken(id), 'user': userJson(userById(id)), 'created': true});
  }

  Handler socialRoute(String provider, bool enabled, String field) => authLimited((r) async {
        if (!enabled) throw ApiError(404, 'not_found', 'Not found.');
        final b = await body(r);
        final tok = str(b, field, max: 8000);
        final google = provider == 'google';
        final claims = await verifier.verify(
          tok,
          jwksUrl: Uri.parse(google
              ? 'https://www.googleapis.com/oauth2/v3/certs'
              : 'https://appleid.apple.com/auth/keys'),
          issuers: google
              ? {'accounts.google.com', 'https://accounts.google.com'}
              : {'https://appleid.apple.com'},
          audiences: google ? cfg.googleAudiences : [cfg.appleServiceId!],
        );
        if (claims == null) throw _unauth;
        return socialLogin(provider, claims, b['displayName']);
      });

  Future<Response> appleCallback(Request r) async {
    final tooBig = ApiError(413, 'payload_too_large', 'Request body too large.');
    if ((r.contentLength ?? 0) > _maxBody) throw tooBig;
    final bytes = BytesBuilder(copy: false);
    await for (final c in r.read()) {
      bytes.add(c);
      if (bytes.length > _maxBody) throw tooBig;
    }
    final form = utf8.decode(bytes.takeBytes(), allowMalformed: true);
    // urlencoded bodies are plain ASCII; refuse anything that could break out of the URL.
    if (!RegExp(r'^[A-Za-z0-9%+=&._~*-]*$').hasMatch(form)) throw _bad('Invalid form body.');
    return Response(303, headers: {
      'location':
          'intent://callback?$form#Intent;package=pt.portulingo.portulingo;scheme=signinwithapple;end',
    });
  }

  final router = Router(notFoundHandler: (r) => throw ApiError(404, 'not_found', 'Not found.'))
    ..get('/v1/health', (Request r) => _json(200, {'ok': true}))
    ..get('/v1/auth/providers', (Request r) => _json(200, {
          'google': cfg.google ? {'clientId': cfg.googleClientId} : null,
          'apple': cfg.apple
              ? {'serviceId': cfg.appleServiceId, 'redirectUri': cfg.redirectUri}
              : null,
        }))
    ..post('/v1/auth/google', socialRoute('google', cfg.google, 'idToken'))
    ..post('/v1/auth/apple', socialRoute('apple', cfg.apple, 'identityToken'))
    ..post('/v1/auth/apple/callback', authLimited(appleCallback))
    ..post('/v1/auth/register', authLimited(register))
    ..post('/v1/auth/login', authLimited(login))
    ..post('/v1/auth/logout', (Request r) {
      final hash = authUser(r, wantHash: true);
      db.execute('DELETE FROM sessions WHERE token_hash=?', [hash]);
      return Response(204);
    })
    ..get('/v1/me', authed((r, uid) => _json(200, {'user': userJson(userById(uid))})))
    ..patch('/v1/me', authed((r, uid) async {
      final b = await body(r);
      if (!b.containsKey('displayName') && !b.containsKey('avatar')) {
        throw _bad('Nothing to update.');
      }
      final dn = b.containsKey('displayName') ? name(b) : null;
      final av = b.containsKey('avatar') ? avatar(b) : null;
      db.execute(
          'UPDATE users SET display_name=coalesce(?,display_name), avatar=coalesce(?,avatar) WHERE id=?',
          [dn, av, uid]);
      return _json(200, {'user': userJson(userById(uid))});
    }))
    ..post('/v1/me/password', authed((r, uid) async {
      final b = await body(r);
      final np = password(b, 'newPassword');
      if (userById(uid)['pw_hash'] != null) {
        await reauth(uid, str(b, 'currentPassword', max: 128));
      }
      final salt = randomBytes(16);
      final hash = await pbkdf2(np, salt, iterations);
      db.execute('BEGIN');
      db.execute('UPDATE users SET pw_algo=?,pw_iter=?,pw_salt=?,pw_hash=? WHERE id=?',
          [_algo, iterations, salt, hash, uid]);
      db.execute('DELETE FROM sessions WHERE user_id=?', [uid]);
      final t = issueToken(uid);
      db.execute('COMMIT');
      return _json(200, {'token': t});
    }))
    ..delete('/v1/me', authed((r, uid) async {
      final b = await body(r);
      if (userById(uid)['pw_hash'] != null) {
        await reauth(uid, str(b, 'password', max: 128));
      } else if (b['confirm'] != 'DELETE') {
        throw _bad('Send {"confirm": "DELETE"} to delete this account.');
      }
      db.execute('DELETE FROM users WHERE id=?', [uid]); // cascades
      return Response(204);
    }))
    ..get('/v1/progress', authed((r, uid) {
      final p = db.select('SELECT data, updated_at FROM progress WHERE user_id=?', [uid]);
      return _json(200, {
        'data': p.isEmpty ? null : jsonDecode(p.first['data'] as String),
        'updatedAt': p.isEmpty ? null : p.first['updated_at'],
      });
    }))
    ..put('/v1/progress', authed((r, uid) async {
      final b = await body(r);
      final data = b['data'], xp = b['totalXp'];
      if (data is! Map) throw _bad('"data" must be an object.');
      if (xp is! int || xp < 0 || xp > 1000000000) throw _bad('Invalid "totalXp".');
      final enc = jsonEncode(data);
      if (utf8.encode(enc).length > _maxProgress) {
        throw ApiError(413, 'payload_too_large', 'Progress data too large.');
      }
      final at = iso(clock());
      db.execute('BEGIN');
      try {
        db.execute(
            'INSERT INTO progress VALUES (?,?,?) ON CONFLICT(user_id) DO UPDATE SET data=excluded.data, updated_at=excluded.updated_at',
            [uid, enc, at]);
        final last = userById(uid)['last_total_xp'] as int?;
        final delta = last == null ? 0 : (xp - last).clamp(0, _maxWeeklyGain);
        db.execute('UPDATE users SET last_total_xp=? WHERE id=?', [xp, uid]);
        if (delta > 0) {
          db.execute(
              'INSERT INTO league_xp VALUES (?,?,?) ON CONFLICT(user_id,week) DO UPDATE SET xp=xp+excluded.xp',
              [uid, iso(weekStartOf(clock())), delta]);
        }
        db.execute('COMMIT');
      } catch (_) {
        db.execute('ROLLBACK');
        rethrow;
      }
      return _json(200, {'updatedAt': at});
    }))
    ..get('/v1/league', authed((r, uid) => league(uid)));

  Handler guard(Handler inner) => (req) async {
        Response res;
        try {
          res = await inner(req);
        } on ApiError catch (e) {
          res = _json(e.status, {'error': e.code, 'message': e.message}, headers: {
            if (e.retryAfter != null) 'retry-after': '${e.retryAfter}',
          });
        } catch (e) {
          stderr.writeln('${DateTime.now().toUtc().toIso8601String()} 500 ${req.method} ${req.url.path} ${e.runtimeType}');
          res = _json(500, {'error': 'server_error', 'message': 'Internal server error.'});
        }
        final p = req.url.path;
        return res.change(headers: {
          'x-content-type-options': 'nosniff',
          'x-frame-options': 'DENY',
          'referrer-policy': 'no-referrer',
          if (p != 'v1/health') 'cache-control': 'no-store',
        });
      };

  return const Pipeline().addMiddleware((i) => guard(i)).addHandler(router.call);
}

String _uuid() {
  final b = randomBytes(16);
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}
