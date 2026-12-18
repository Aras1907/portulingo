import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/net/api.dart';
import 'package:portulingo/screens/leagues.dart';
import 'package:portulingo/state/account.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fake_backend.dart';

Future<Account> signedIn(FakeBackend b) async {
  final a = Account(backend: b..session = ana);
  await a.init(await SharedPreferences.getInstance());
  return a;
}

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

  testWidgets('signed out: friendly sign-in card, no rows', (t) async {
    await pumpPage(t, Account(backend: FakeBackend()));
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(find.text('I ALREADY HAVE AN ACCOUNT'), findsOneWidget);
    expect(find.textContaining('XP'), findsNothing);
  });

  testWidgets('signed in: shows only real rows', (t) async {
    final b = FakeBackend()
      ..board = LeagueData(tier: 1, endsAt: DateTime.utc(2099), rows: const [
        LeagueEntry('Zeca', '🐢', 200),
        LeagueEntry('Ana', '🐓', 120, me: true),
      ], lastResult: const LeagueLastResult(0, 3, 'promoted'));
    await pumpPage(t, await signedIn(b));
    expect(find.text('Zeca'), findsOneWidget);
    expect(find.text('Ana (you)'), findsOneWidget);
    expect(find.text('200 XP'), findsOneWidget);
    expect(find.textContaining('Liga Cortiça'), findsOneWidget);
    expect(find.textContaining('Last week: #3'), findsOneWidget);
    expect(app.leagueTier, 1); // tier is kept for the profile
    await t.pump(const Duration(seconds: 6)); // let the debounced sync fire
  });

  testWidgets('offline: retry state, still signed in', (t) async {
    final b = FakeBackend();
    final a = await signedIn(b);
    b.fail = const ApiException('network', '');
    await pumpPage(t, a);
    expect(find.text('TRY AGAIN'), findsOneWidget);
    expect(a.signedIn, true);
  });
}
