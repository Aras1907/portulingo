import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:portulingo/net/api.dart';
import 'package:portulingo/state/account.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const userJson = {'id': 'u1', 'email': 'a@b.pt', 'displayName': 'Ana', 'avatar': '🐓', 'createdAt': '2026-01-01T00:00:00Z'};

http.Response json(int code, Object body, {Map<String, String> headers = const {}}) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), code, headers: {'content-type': 'application/json; charset=utf-8', ...headers});

Api apiWith(Future<http.Response> Function(http.Request) h) => Api(client: MockClient(h), base: 'http://test/');

void main() {
  test('login parses token and user and sends JSON', () async {
    late http.Request seen;
    final api = apiWith((r) async {
      seen = r;
      return json(200, {'token': 't1', 'user': userJson});
    });
    final (t, u) = await api.login('a@b.pt', 'secret123');
    expect(t, 't1');
    expect(u.displayName, 'Ana');
    expect(u.avatar, '🐓');
    expect(seen.url.toString(), 'http://test/v1/auth/login');
    expect(jsonDecode(seen.body), {'email': 'a@b.pt', 'password': 'secret123'});
    expect(seen.headers.containsKey('Authorization'), false);
  });

  test('authenticated calls send the bearer token; 204 is fine; PATCH omits null fields', () async {
    final seen = <http.Request>[];
    final api = apiWith((r) async {
      seen.add(r);
      return r.method == 'PATCH' ? json(200, {'user': userJson}) : http.Response('', 204);
    })..token = 'tok';
    await api.logout();
    await api.updateMe(displayName: 'Ana');
    expect(seen[0].headers['Authorization'], 'Bearer tok');
    expect(jsonDecode(seen[1].body), {'displayName': 'Ana'});
  });

  test('error codes map to ApiException with friendly text', () async {
    for (final c in {
      'invalid_input': 400, 'unauthorized': 401, 'wrong_password': 403, 'not_found': 404, 'email_taken': 409,
      'payload_too_large': 413, 'rate_limited': 429, 'server_error': 500,
    }.entries) {
      final api = apiWith((_) async => json(c.value, {'error': c.key, 'message': 'm'}, headers: {'retry-after': '30'}));
      final e = await api.me().then<ApiException?>((_) => null, onError: (Object e) => e as ApiException);
      expect(e!.code, c.key);
      expect(e.status, c.value);
      expect(e.friendly, isNotEmpty);
      if (c.key == 'rate_limited') {
        expect(e.retryAfter, 30);
        expect(e.friendly, contains('30'));
      }
    }
  });

  test('unreachable server and garbage replies', () async {
    final down = apiWith((_) async => throw const SocketException('no route'));
    await expectLater(down.health(), throwsA(isA<ApiException>().having((e) => e.isNetwork, 'network', true)));
    final html = apiWith((_) async => http.Response('<html>', 502));
    await expectLater(html.me(), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'server_error')));
    final bad = apiWith((_) async => http.Response('nope', 200));
    await expectLater(bad.me(), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'server_error')));
  });

  test('sync payload excludes device-only keys', () async {
    SharedPreferences.setMockInitialValues({
      'xp': 120, 'done': ['u1l1'], 'name': 'Ana', 'themeMode': 2, 'soundEnabled': false, 'hapticsEnabled': true,
      'speakingEnabled': true, 'listeningEnabled': true, 'reminderOn': true, 'reminderMinutes': 600, 'onboarded': true,
    });
    final d = syncData(await SharedPreferences.getInstance());
    expect(d.keys.toSet(), {'xp', 'done', 'name'});
    expect(d['done'], ['u1l1']);
    for (final k in deviceOnlyKeys) {
      expect(d.containsKey(k), false);
    }
  });

  group('Account sync', () {
    late List<http.Request> calls;
    late Map<String, dynamic>? serverData;

    Future<Account> make(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final p = await SharedPreferences.getInstance();
      app = AppState(p);
      calls = [];
      final a = Account(
        api: apiWith((r) async {
          calls.add(r);
          switch ('${r.method} ${r.url.path}') {
            case 'POST /v1/auth/login':
              return json(200, {'token': 'tk', 'user': userJson});
            case 'GET /v1/progress':
              return json(200, {'data': serverData, 'updatedAt': serverData == null ? null : '2026-01-02T00:00:00Z'});
            case 'PUT /v1/progress':
              return json(200, {'updatedAt': '2026-01-02T00:00:00Z'});
          }
          return json(404, {'error': 'not_found', 'message': ''});
        }),
        store: MemoryTokenStore(),
        debounce: const Duration(milliseconds: 20),
      );
      await a.init(p);
      return a;
    }

    test('fresh device restores server progress and keeps device settings', () async {
      serverData = {'xp': 300, 'done': ['u1l1', 'u1l2'], 'name': 'Rita'};
      final a = await make({'themeMode': 2});
      await a.login('a@b.pt', 'secret123');
      expect(await a.reconcile(), isNull);
      expect(app.xp, 300);
      expect(app.completed, {'u1l1', 'u1l2'});
      expect(app.name, 'Rita');
      expect(app.themeMode, 2);
      expect(calls.where((c) => c.method == 'PUT'), isEmpty);
      a.dispose();
    });

    test('both sides have progress: conflict, then keeping the device uploads it', () async {
      serverData = {'xp': 300, 'done': ['u1l1', 'u1l2']};
      final a = await make({'xp': 50, 'done': ['u1l1']});
      await a.login('a@b.pt', 'secret123');
      final c = (await a.reconcile())!;
      expect((c.serverXp, c.serverLessons, c.localXp, c.localLessons), (300, 2, 50, 1));
      expect(app.xp, 50);
      expect(calls.where((x) => x.method == 'PUT'), isEmpty);
      await a.resolve(c, useServer: false);
      final put = calls.singleWhere((x) => x.method == 'PUT');
      expect(jsonDecode(put.body)['totalXp'], 50);
      expect((jsonDecode(put.body)['data'] as Map).containsKey('themeMode'), false);
      a.dispose();
    });

    test('server has nothing: local progress is uploaded; sign-out keeps it', () async {
      serverData = null;
      final a = await make({'xp': 50, 'done': ['u1l1']});
      await a.login('a@b.pt', 'secret123');
      expect(await a.reconcile(), isNull);
      expect(calls.where((x) => x.method == 'PUT'), hasLength(1));
      await a.signOut();
      expect(a.signedIn, false);
      expect(app.xp, 50);
      a.dispose();
    });
  });
}
