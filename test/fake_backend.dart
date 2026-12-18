import 'package:portulingo/net/api.dart';
import 'package:portulingo/state/league.dart';

const ana = ApiUser('u1', 'a@b.pt', 'Ana', '🐓');
const gil = ApiUser('u2', 'g@b.pt', 'Gil', '🙂', hasPassword: false, providers: ['google']);

/// In-memory [Backend]: records calls, can be told to fail.
class FakeBackend implements Backend {
  ApiUser? session;
  Map<String, dynamic>? server;
  final puts = <(Map<String, dynamic>, int)>[];
  final calls = <String>[];
  ApiException? fail; // thrown by every call when set
  bool cancel = false, appleOn = false;
  LeagueData? board;

  Future<T> _do<T>(String name, T Function() f) async {
    calls.add(name);
    if (fail != null) throw fail!;
    return f();
  }

  @override
  Providers get providers => Providers(google: true, apple: appleOn);
  @override
  Future<ApiUser?> restore() async => session;
  @override
  Future<ApiUser> register(String e, String p, String n) => _do('register', () => session = ApiUser('u1', e, n, ''));
  @override
  Future<ApiUser> login(String e, String p) => _do('login', () => session = ana);
  @override
  Future<void> resetPassword(String e) => _do('reset:$e', () {});
  bool verifiedOnServer = false;
  @override
  Future<void> sendVerification() => _do('sendVerification', () {});
  @override
  Future<bool> checkVerified() => _do('checkVerified', () => verifiedOnServer);
  @override
  Future<ApiUser?> google() => _do('google', () => cancel ? null : session = gil);
  @override
  Future<ApiUser?> apple() => _do('apple', () => cancel ? null : session = gil);
  @override
  Future<void> signOut() => _do('signOut', () => session = null);
  @override
  Future<ApiUser> updateMe(ApiUser me, {String? displayName, String? avatar}) =>
      _do('updateMe', () => ApiUser(me.id, me.email, displayName ?? me.displayName, avatar ?? me.avatar));
  @override
  Future<void> changePassword(String? c, String n) => _do('changePassword', () {});
  @override
  Future<void> deleteMe(String? p) => _do('deleteMe', () => session = null);
  @override
  Future<Map<String, dynamic>?> getProgress() => _do('getProgress', () => server);
  @override
  Future<void> putProgress(Map<String, dynamic> d, int xp) => _do('putProgress', () => puts.add((d, xp)));
  @override
  Future<void> syncLeague(ApiUser me, int weekXp) => _do('syncLeague', () {});
  @override
  Future<LeagueData> league(ApiUser me, int weekXp) => _do('league', () => board!);
}
