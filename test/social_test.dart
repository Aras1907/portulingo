import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/screens/account.dart';
import 'package:portulingo/screens/auth.dart';
import 'package:portulingo/state/account.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fake_backend.dart';

void main() {
  late FakeBackend b;

  Future<Account> make() async {
    SharedPreferences.setMockInitialValues({});
    app = AppState(await SharedPreferences.getInstance());
    b = FakeBackend();
    return account = Account(backend: b);
  }

  test('google sign-in signs in a password-less user and sets the name', () async {
    final a = await make();
    expect(await a.signInWithGoogle(), true);
    expect(a.user!.hasPassword, false);
    expect(app.name, 'Gil');
  });

  test('cancel is silent', () async {
    final a = await make();
    b.cancel = true;
    expect(await a.signInWithGoogle(), false);
    expect(a.signedIn, false);
  });

  testWidgets('only enabled providers get a button', (t) async {
    await make();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SocialButtons(onSignedIn: () {}))));
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing);
    b.appleOn = true;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SocialButtons(key: UniqueKey(), onSignedIn: () {}))));
    expect(find.text('Continue with Apple'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    app.dispose(); // stops its periodic timer
  });

  testWidgets('forgot password needs an email, then sends the reset', (t) async {
    await make();
    await t.pumpWidget(const MaterialApp(home: AuthScreen(signIn: true)));
    await t.tap(find.text('FORGOT PASSWORD?'));
    await t.pump();
    expect(find.text('Type your email above first.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Email'), 'a@b.pt');
    await t.tap(find.text('FORGOT PASSWORD?'));
    await t.pump();
    expect(b.calls, contains('reset:a@b.pt'));
    await t.pump(const Duration(seconds: 6)); // let the toast go
    app.dispose();
  });

  testWidgets('password-less user sees Set a password and DELETE confirmation', (t) async {
    final a = await make();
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
    await t.pump(const Duration(seconds: 6)); // debounced sync from the sign-in
    app.dispose();
  });
}
