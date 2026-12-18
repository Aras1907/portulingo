import 'package:flutter_test/flutter_test.dart';
import 'package:portulingo/net/api.dart';
import 'package:portulingo/state/account.dart';
import 'package:portulingo/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fake_backend.dart';

void main() {
  test('friendly texts exist for every code', () {
    for (final c in ['network', 'invalid_input', 'unauthorized', 'wrong_password', 'email_taken', 'rate_limited', 'recent_login', 'social_failed', 'x']) {
      expect(ApiException(c, '').friendly, isNotEmpty);
    }
    expect(const ApiException('rate_limited', '', retryAfter: 30).friendly, contains('30'));
  });

  test('sync payload excludes device-only keys', () async {
    SharedPreferences.setMockInitialValues({
      'xp': 120, 'done': ['u1l1'], 'name': 'Ana', 'themeMode': 2, 'soundEnabled': false, 'hapticsEnabled': true,
      'speakingEnabled': true, 'listeningEnabled': true, 'reminderOn': true, 'reminderMinutes': 600, 'onboarded': true,
    });
    final d = syncData(await SharedPreferences.getInstance());
    expect(d.keys.toSet(), {'xp', 'done', 'name'});
    expect(d['done'], ['u1l1']);
  });

  test('league week rules', () {
    expect(weekStartOf(DateTime.utc(2026, 12, 18, 15)), DateTime.utc(2026, 12, 14)); // Friday -> Monday
    expect(weekStartOf(DateTime.utc(2026, 12, 14)), DateTime.utc(2026, 12, 14));
    expect(closeWeek(0, 1, 3), (1, 'promoted'));
    expect(closeWeek(9, 1, 3), (9, 'stayed')); // top tier
    expect(closeWeek(2, 8, 10), (2, 'stayed')); // small league: nobody demoted
    expect(closeWeek(2, 20, 20), (1, 'demoted'));
    expect(closeWeek(0, 20, 20), (0, 'stayed'));
    final daily = {'2026-12-14': 10, '2026-12-20': 5, '2026-12-21': 99, '2026-12-13': 99};
    expect(weekXpOf(daily, DateTime.utc(2026, 12, 14)), 15);
  });

  group('Account sync', () {
    late FakeBackend b;

    Future<Account> make(Map<String, Object> prefs) async {
      SharedPreferences.setMockInitialValues(prefs);
      final p = await SharedPreferences.getInstance();
      app = AppState(p);
      b = FakeBackend();
      final a = Account(backend: b, debounce: const Duration(milliseconds: 20));
      await a.init(p);
      return a;
    }

    test('fresh device restores synced progress and keeps device settings', () async {
      final a = await make({'themeMode': 2});
      b.server = {'xp': 300, 'done': ['u1l1', 'u1l2'], 'name': 'Rita'};
      await a.login('a@b.pt', 'secret123');
      expect(await a.reconcile(), isNull);
      expect(app.xp, 300);
      expect(app.completed, {'u1l1', 'u1l2'});
      expect(app.name, 'Rita');
      expect(app.themeMode, 2);
      expect(b.puts, isEmpty);
    });

    test('both sides ahead in different ways: conflict, then keeping the device uploads it', () async {
      final a = await make({'xp': 50, 'done': ['u1l1', 'u1l3', 'u1l4']});
      b.server = {'xp': 300, 'done': ['u1l1', 'u1l2']};
      await a.login('a@b.pt', 'secret123');
      final c = (await a.reconcile())!;
      expect((c.serverXp, c.serverLessons, c.localXp, c.localLessons), (300, 2, 50, 3));
      expect(b.puts, isEmpty);
      await a.resolve(c, useServer: false);
      expect(b.puts.single.$2, 50);
      expect(b.puts.single.$1.containsKey('themeMode'), false);
      expect(b.calls, contains('syncLeague'));
    });

    test('server ahead: taken without asking; device ahead: uploaded without asking', () async {
      final a = await make({'xp': 50, 'done': ['u1l1']});
      b.server = {'xp': 300, 'done': ['u1l1', 'u1l2']};
      await a.login('a@b.pt', 'secret123');
      expect(await a.reconcile(), isNull);
      expect(app.xp, 300);
      expect(b.puts, isEmpty);
      app.update(() => app.xp = 400);
      b.server = {'xp': 300, 'done': ['u1l1', 'u1l2']};
      expect(await a.resync(), isNull);
      expect(b.puts.last.$2, 400);
    });

    test('a saved session waits for the server before uploading, then catches up', () async {
      SharedPreferences.setMockInitialValues({'xp': 50, 'done': ['u1l1']});
      final p = await SharedPreferences.getInstance();
      app = AppState(p);
      b = FakeBackend()..session = ana..server = {'xp': 900, 'done': ['u1l1', 'u1l2', 'u1l3']};
      final a = Account(backend: b, debounce: const Duration(milliseconds: 20));
      await a.init(p);
      expect(a.ready, isFalse);
      app.update(() => app.name = 'Old phone');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(b.puts, isEmpty); // never overwrites the newer account data
      b.fail = const ApiException('network', '');
      await expectLater(a.resync(), throwsA(isA<ApiException>()));
      expect(a.ready, isFalse);
      b.fail = null;
      expect(await a.resync(), isNull);
      expect(app.xp, 900);
      expect(a.ready, isTrue);
    });

    test('nothing synced yet: local progress is uploaded; sign-out keeps it', () async {
      final a = await make({'xp': 50, 'done': ['u1l1']});
      await a.login('a@b.pt', 'secret123');
      expect(await a.reconcile(), isNull);
      expect(b.puts, hasLength(1));
      await a.signOut();
      expect(a.signedIn, false);
      expect(app.xp, 50);
    });

    test('changes are uploaded after the debounce, once', () async {
      final a = await make({});
      await a.login('a@b.pt', 'x');
      await a.reconcile();
      b.puts.clear();
      app.update(() => app.name = 'Rui');
      app.update(() => app.name = 'Rui2');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(b.puts, hasLength(1));
      expect(b.puts.single.$1['name'], 'Rui2');
    });

    test('saved session is restored; an expired one signs out, offline does not', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      app = AppState(p);
      b = FakeBackend()..session = ana;
      final a = Account(backend: b);
      await a.init(p);
      expect(a.user!.displayName, 'Ana');
      b.fail = const ApiException('network', '');
      await expectLater(a.updateProfile(avatar: '🐢'), throwsA(isA<ApiException>()));
      expect(a.signedIn, true);
      b.fail = const ApiException('unauthorized', '');
      await expectLater(a.updateProfile(avatar: '🐢'), throwsA(isA<ApiException>()));
      expect(a.signedIn, false);
    });

    test('register sets the profile name; reset password trims the email', () async {
      final a = await make({});
      await a.register(' z@b.pt ', 'secret123', ' Zé ');
      expect(app.name, 'Zé');
      await a.resetPassword(' z@b.pt ');
      expect(b.calls, contains('reset:z@b.pt'));
    });

    test('email confirmation: stays unconfirmed until the link is opened', () async {
      final a = await make({});
      await a.login('z@b.pt', 'secret123');
      a.user = const ApiUser('u1', 'z@b.pt', 'Zé', '', verified: false); // the fake's login returns a confirmed user
      await a.sendVerification();
      expect(b.calls, contains('sendVerification'));
      expect(await a.refreshVerified(), isFalse);
      expect(a.user!.verified, isFalse);
      b.verifiedOnServer = true;
      expect(await a.refreshVerified(), isTrue);
      expect(a.user!.verified, isTrue);
      expect(a.user!.email, 'z@b.pt');
    });
  });
}
