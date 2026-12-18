import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:portulingo/net/api.dart';
import 'package:portulingo/screens/leagues.dart';
import 'package:portulingo/state/account.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

const leagueJson = {
  'tier': 1, 'weekStart': '2026-12-14T00:00:00Z', 'endsAt': '2099-12-21T00:00:00Z', 'promoteTop': 7, 'demoteBottom': 5,
  'rows': [
    {'displayName': 'Zeca', 'avatar': '🐢', 'weeklyXp': 200, 'me': false},
    {'displayName': 'Ana', 'avatar': '🐓', 'weeklyXp': 120, 'me': true},
  ],
  'lastResult': {'tier': 0, 'rank': 3, 'change': 'promoted'},
};

Future<void> pumpPage(WidgetTester t, Account a) async {
  account = a;
  await t.pumpWidget(MaterialApp(home: Scaffold(body: const LeaguesPage())));
  await t.pumpAndSettle();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
  });

  test('LeagueData parses the API reply', () {
    final d = LeagueData.fromJson(leagueJson);
    expect(d.tier, 1);
    expect(d.rows.map((r) => r.name), ['Zeca', 'Ana']);
    expect(d.rows[1].me, true);
    expect(d.lastResult!.change, 'promoted');
    expect(LeagueData.fromJson({...leagueJson, 'lastResult': null}).lastResult, isNull);
  });

  testWidgets('signed out: friendly sign-in card, no rows', (t) async {
    await pumpPage(t, Account(store: MemoryTokenStore()));
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(find.text('I ALREADY HAVE AN ACCOUNT'), findsOneWidget);
    expect(find.textContaining('XP'), findsNothing);
  });

  testWidgets('signed in: shows only real rows from the server', (t) async {
    final store = MemoryTokenStore();
    await store.write('token', 'tk');
    await store.write('user', jsonEncode({'id': 'u1', 'email': 'a@b.pt', 'displayName': 'Ana', 'avatar': '🐓'}));
    final a = Account(
      api: Api(client: MockClient((r) async => http.Response(jsonEncode(r.url.path == '/v1/league' ? leagueJson : {'user': {'id': 'u1', 'email': 'a@b.pt', 'displayName': 'Ana', 'avatar': '🐓'}}), 200, headers: {'content-type': 'application/json'})), base: 'http://test'),
      store: store,
    );
    await a.init(await SharedPreferences.getInstance());
    await pumpPage(t, a);
    expect(find.text('Zeca'), findsOneWidget);
    expect(find.text('Ana (you)'), findsOneWidget);
    expect(find.text('200 XP'), findsOneWidget);
    expect(find.textContaining('Liga Cortiça'), findsOneWidget);
    expect(find.textContaining('Last week: #3'), findsOneWidget);
    expect(app.leagueTier, 1); // tier from the server is kept for the profile
    await t.pump(const Duration(seconds: 6)); // let the debounced progress sync fire
  });

  testWidgets('server unreachable: retry state', (t) async {
    final store = MemoryTokenStore();
    await store.write('token', 'tk');
    await store.write('user', jsonEncode({'id': 'u1', 'email': 'a@b.pt', 'displayName': 'Ana', 'avatar': ''}));
    final a = Account(api: Api(client: MockClient((r) async => throw http.ClientException('down')), base: 'http://test'), store: store);
    await a.init(await SharedPreferences.getInstance());
    await pumpPage(t, a);
    expect(find.text('TRY AGAIN'), findsOneWidget);
    expect(a.signedIn, true); // offline never signs the user out
  });
}
