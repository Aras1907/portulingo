import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:portulingo/net/api.dart';
import 'package:portulingo/screens/account.dart';
import 'package:portulingo/screens/auth.dart';
import 'package:portulingo/state/account.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response j(int c, Object b) => http.Response.bytes(utf8.encode(jsonEncode(b)), c, headers: {'content-type': 'application/json'});

const googleUser = {'id': 'u2', 'email': 'g@b.pt', 'displayName': 'Gil', 'avatar': '🙂', 'hasPassword': false, 'providers': ['google']};
const both = {'google': {'clientId': 'gid'}, 'apple': {'serviceId': 'sid', 'redirectUri': 'https://x/cb'}};

class FakeSocial implements SocialAuth {
  bool cancel = false;
  String? gotClient;
  @override
  Future<String?> googleIdToken(String id) async {
    gotClient = id;
    return cancel ? null : 'gtok';
  }

  @override
  Future<({String token, String? name})?> appleIdentity(String s, String r) async => cancel ? null : (token: 'atok', name: 'Ana Z');
}

void main() {
  late List<http.Request> calls;
  late FakeSocial fake;

  Future<Account> make(Future<http.Response> Function(http.Request) h) async {
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
    calls = [];
    fake = FakeSocial();
    return account = Account(
      api: Api(client: MockClient((r) async { calls.add(r); return h(r); }), base: 'http://t'),
      store: MemoryTokenStore(),
      social: fake,
    );
  }

  Future<http.Response> server(http.Request r) async => switch (r.url.path) {
        '/v1/auth/providers' => j(200, both),
        '/v1/auth/google' || '/v1/auth/apple' => j(200, {'token': 't', 'user': googleUser, 'created': true}),
        _ => j(404, {'error': 'not_found', 'message': ''}),
      };

  test('providers parsing', () {
    final p = Providers.fromJson(both);
    expect((p.googleClientId, p.appleServiceId, p.appleRedirectUri), ('gid', 'sid', 'https://x/cb'));
    final n = Providers.fromJson({'google': null, 'apple': null});
    expect((n.google, n.apple), (false, false));
  });

  test('google and apple sign-in hit the right endpoint with the token', () async {
    final a = await make(server);
    await a.loadProviders();
    expect(await a.signInWithGoogle(), true);
    expect(fake.gotClient, 'gid');
    var c = calls.last;
    expect(c.url.path, '/v1/auth/google');
    expect(jsonDecode(c.body), {'idToken': 'gtok'});
    expect(a.user!.hasPassword, false);
    expect(await a.signInWithApple(), true);
    c = calls.last;
    expect(c.url.path, '/v1/auth/apple');
    expect(jsonDecode(c.body), {'identityToken': 'atok', 'displayName': 'Ana Z'});
  });

  test('cancel is silent', () async {
    final a = await make(server);
    await a.loadProviders();
    fake.cancel = true;
    expect(await a.signInWithGoogle(), false);
    expect(a.signedIn, false);
    expect(calls.where((c) => c.url.path.contains('google')), isEmpty);
  });

  testWidgets('social buttons hidden when server is unreachable', (t) async {
    await make((_) async => throw const SocketException('down'));
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SocialButtons(onSignedIn: () {}))));
    await t.pumpAndSettle();
    expect(find.textContaining('Continue with'), findsNothing);
    app.dispose();
  });

  testWidgets('social buttons shown when providers are configured; only the configured ones', (t) async {
    await make((r) async => j(200, {'google': {'clientId': 'gid'}, 'apple': null}));
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SocialButtons(onSignedIn: () {}))));
    await t.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing);
    app.dispose();
  });

  testWidgets('password-less user sees Set a password and DELETE confirmation', (t) async {
    final a = await make(server);
    await a.loadProviders();
    await a.signInWithGoogle();
    await t.pumpWidget(const MaterialApp(home: AccountScreen()));
    expect(find.text('Set a password'), findsOneWidget);
    expect(find.text('Change password'), findsNothing);
    expect(find.text('Signed in with Google'), findsOneWidget);
    await t.ensureVisible(find.text('Delete account'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete account'));
    await t.pumpAndSettle();
    expect(find.text('Type DELETE to confirm'), findsOneWidget);
    app.dispose();
  });
}
