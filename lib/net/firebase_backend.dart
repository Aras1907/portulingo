import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import '../state/league.dart';
import 'api.dart';

/// Apple sign-in stays hidden until it is set up in Firebase: build with --dart-define=APPLE_SIGNIN=true.
const _appleOn = bool.fromEnvironment('APPLE_SIGNIN');

/// Data layout (see firestore.rules):
///   users/{uid}  private: progress map, totalXp, avatar, updatedAt
///   league/{uid} readable by signed-in players: name, avatar, tier, week, xp (+ prev* of the last closed week)
class FirebaseBackend implements Backend {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _league => _db.collection('league');
  DocumentReference<Map<String, dynamic>> _userDoc(String uid) => _db.collection('users').doc(uid);
  bool _gInit = false;
  DateTime? _leagueWeek; // week my league row was last written for; skips re-reading it on every sync

  @override
  Providers get providers => const Providers(google: true, apple: _appleOn);

  User get _me => _auth.currentUser ?? (throw const ApiException('unauthorized', ''));

  Future<T> _w<T>(Future<T> Function() f, {bool reauth = false}) async {
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      throw switch (e.code) {
        'email-already-in-use' => const ApiException('email_taken', ''),
        'invalid-email' => const ApiException('invalid_input', "That email address doesn't look right."),
        'weak-password' => const ApiException('invalid_input', 'Choose a longer password (8 or more characters).'),
        'wrong-password' || 'invalid-credential' || 'user-mismatch' when reauth => const ApiException('wrong_password', ''),
        'wrong-password' || 'invalid-credential' || 'user-not-found' || 'user-disabled' || 'user-token-expired' =>
          const ApiException('unauthorized', ''),
        'requires-recent-login' || 'credential-already-in-use' => const ApiException('recent_login', ''),
        'too-many-requests' => const ApiException('rate_limited', ''),
        'network-request-failed' => const ApiException('network', ''),
        'account-exists-with-different-credential' =>
          const ApiException('social_failed', 'This email already has an account. Sign in with your email and password first.'),
        'operation-not-allowed' => const ApiException('social_failed', 'This sign-in method is not turned on yet.'),
        _ => ApiException('server_error', e.code),
      };
    } on FirebaseException catch (e) {
      throw switch (e.code) {
        'unavailable' || 'deadline-exceeded' => const ApiException('network', ''),
        'unauthenticated' => const ApiException('unauthorized', ''),
        _ => ApiException('server_error', e.code),
      };
    } on TimeoutException {
      throw const ApiException('network', '');
    }
  }

  Future<ApiUser> _user(User u, {String? avatar}) async {
    var a = avatar;
    if (a == null) {
      try {
        a = (await _userDoc(u.uid).get(const GetOptions(source: Source.cache))).data()?['avatar'] as String?;
      } catch (_) {
        try {
          a = (await _userDoc(u.uid).get().timeout(const Duration(seconds: 5))).data()?['avatar'] as String?;
        } catch (_) {} // the avatar is cosmetic: never block sign-in on it
      }
    }
    final ids = [for (final p in u.providerData) p.providerId];
    final name = u.displayName?.trim() ?? '';
    return ApiUser(u.uid, u.email ?? '', name.isEmpty ? 'Aprendiz' : name, a ?? '', hasPassword: ids.contains('password'), verified: u.emailVerified, providers: [
      if (ids.contains('password')) 'password',
      if (ids.contains('google.com')) 'google',
      if (ids.contains('apple.com')) 'apple',
    ]);
  }

  @override
  Future<ApiUser?> restore() async {
    var u = _auth.currentUser;
    // In a browser the saved session loads a moment after start-up, so wait for it.
    if (u == null && kIsWeb) u = await _auth.authStateChanges().first.timeout(const Duration(seconds: 5), onTimeout: () => null);
    return u == null ? null : _user(u);
  }

  @override
  Future<ApiUser> register(String email, String password, String displayName) => _w(() async {
        final c = await _auth.createUserWithEmailAndPassword(email: email, password: password);
        await c.user!.updateDisplayName(displayName);
        await c.user!.reload();
        await _userDoc(c.user!.uid).set({'avatar': ''}, SetOptions(merge: true));
        try {
          await c.user!.sendEmailVerification();
        } catch (_) {} // the account works without it; the Account page can send it again
        return _user(_auth.currentUser!, avatar: '');
      });

  @override
  Future<ApiUser> login(String email, String password) =>
      _w(() async => _user((await _auth.signInWithEmailAndPassword(email: email, password: password)).user!));

  @override
  Future<void> resetPassword(String email) => _w(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> sendVerification() => _w(() => _me.sendEmailVerification());

  @override
  Future<bool> checkVerified() => _w(() async {
        await _me.reload();
        return _me.emailVerified;
      });

  /// Null when the user cancels the Google account picker.
  Future<AuthCredential?> _googleCredential() async {
    final g = GoogleSignIn.instance;
    try {
      if (!_gInit) {
        await g.initialize(); // client id comes from google-services.json (default_web_client_id)
        _gInit = true;
      }
      final t = (await g.authenticate()).authentication.idToken;
      if (t == null) throw const ApiException('social_failed', '');
      return GoogleAuthProvider.credential(idToken: t);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw const ApiException('social_failed', 'Google sign-in did not work. Please try again.');
    }
  }

  static bool _cancelled(FirebaseAuthException e) =>
      const {'canceled', 'web-context-canceled', 'popup-closed-by-user', 'cancelled-popup-request'}.contains(e.code);

  @override
  Future<ApiUser?> google() => _w(() async {
        if (kIsWeb) {
          // google_sign_in can't open its picker on the web; Firebase's popup does the same job.
          try {
            return await _user((await _auth.signInWithPopup(GoogleAuthProvider())).user!);
          } on FirebaseAuthException catch (e) {
            if (_cancelled(e)) return null;
            rethrow;
          }
        }
        final c = await _googleCredential();
        return c == null ? null : _user((await _auth.signInWithCredential(c)).user!);
      });

  @override
  Future<ApiUser?> apple() => _w(() async {
        try {
          return await _user((await _auth.signInWithProvider(AppleAuthProvider()..addScope('email')..addScope('name'))).user!);
        } on FirebaseAuthException catch (e) {
          if (_cancelled(e)) return null;
          rethrow;
        }
      });

  @override
  Future<void> signOut() async {
    _leagueWeek = null;
    await _auth.signOut();
    if (_gInit) {
      try {
        await GoogleSignIn.instance.signOut(); // so the next Google sign-in asks which account
      } catch (_) {}
    }
  }

  @override
  Future<ApiUser> updateMe(ApiUser me, {String? displayName, String? avatar}) => _w(() async {
        final u = _me;
        if (displayName != null) await u.updateDisplayName(displayName);
        await _userDoc(u.uid).set({'avatar': ?avatar}, SetOptions(merge: true));
        try {
          await _league.doc(u.uid).update({'name': ?displayName, 'avatar': ?avatar});
        } on FirebaseException catch (e) {
          if (e.code != 'not-found') rethrow; // no league row yet
        }
        return ApiUser(me.id, me.email, displayName ?? me.displayName, avatar ?? me.avatar, hasPassword: me.hasPassword, verified: me.verified, providers: me.providers);
      });

  @override
  Future<void> changePassword(String? current, String next) => _w(() async {
        final u = _me;
        if (current == null) {
          await u.linkWithCredential(EmailAuthProvider.credential(email: u.email!, password: next));
          return;
        }
        await _w(() => u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: current)), reauth: true);
        await u.updatePassword(next);
      });

  @override
  Future<void> deleteMe(String? password) => _w(() async {
        final u = _me;
        // Firebase only deletes freshly signed-in users, so confirm first.
        if (password != null) {
          await _w(() => u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: password)), reauth: true);
        } else if (u.providerData.any((p) => p.providerId == 'google.com') && kIsWeb) {
          await _w(() => u.reauthenticateWithPopup(GoogleAuthProvider()), reauth: true);
        } else if (u.providerData.any((p) => p.providerId == 'google.com')) {
          final c = await _googleCredential();
          if (c == null) throw const ApiException('social_failed', 'Account not deleted.');
          await _w(() => u.reauthenticateWithCredential(c), reauth: true);
        } else if (u.providerData.any((p) => p.providerId == 'apple.com')) {
          await u.reauthenticateWithProvider(AppleAuthProvider());
        }
        await _league.doc(u.uid).delete();
        await _userDoc(u.uid).delete();
        await u.delete();
        _leagueWeek = null;
      });

  @override
  Future<Map<String, dynamic>?> getProgress() =>
      _w(() async => (await _userDoc(_me.uid).get().timeout(const Duration(seconds: 15))).data()?['progress'] as Map<String, dynamic>?);

  @override
  Future<void> putProgress(Map<String, dynamic> data, int totalXp) => _w(() async {
        final f = _userDoc(_me.uid).set({'progress': data, 'totalXp': totalXp, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
        try {
          await f.timeout(const Duration(seconds: 10));
        } on TimeoutException {
          // offline: Firestore keeps the write queued and sends it when back online
        }
      });

  @override
  Future<void> syncLeague(ApiUser me, int weekXp) => _w(() => _syncLeague(me, weekXp));

  /// Writes my row for the current week, first closing my last week if it has ended.
  /// shortcut: each player closes their own week from the app (free plan has no server code), so a
  /// tampered app can fake its XP; move this to a Cloud Function on the paid plan if cheating shows up.
  Future<Map<String, dynamic>> _syncLeague(ApiUser me, int weekXp) async {
    final uid = _me.uid, ref = _league.doc(uid), week = weekStartOf(DateTime.now());
    final weekTs = Timestamp.fromDate(week);
    if (_leagueWeek == week) {
      final doc = {'name': me.displayName, 'avatar': me.avatar, 'xp': weekXp};
      await ref.update(doc).timeout(const Duration(seconds: 10));
      return doc;
    }
    final d = (await ref.get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 15))).data();
    final Map<String, dynamic> doc;
    if (d == null) {
      doc = {'name': me.displayName, 'avatar': me.avatar, 'tier': 0, 'week': weekTs, 'xp': weekXp};
    } else {
      doc = {...d, 'name': me.displayName, 'avatar': me.avatar, 'xp': weekXp};
      final old = (d['week'] as Timestamp).toDate().toUtc(), tier = (d['tier'] as num).toInt(), oldXp = (d['xp'] as num).toInt();
      if (old.isBefore(week)) {
        var nt = max(0, tier - 1); // no XP that week: drop one tier
        Map<String, dynamic>? last;
        if (oldXp > 0) {
          final ts = Timestamp.fromDate(old);
          Future<int> count(Query<Map<String, dynamic>> q) async => (await q.count().get()).count ?? 0;
          // Players still on that week, plus those who already closed it into prev*.
          final now = _league.where('week', isEqualTo: ts).where('tier', isEqualTo: tier);
          final prev = _league.where('prevWeek', isEqualTo: ts).where('prevTier', isEqualTo: tier);
          final r = await Future.wait([
            count(now.where('xp', isGreaterThan: oldXp)),
            count(prev.where('prevXp', isGreaterThan: oldXp)),
            count(now.where('xp', isGreaterThan: 0)),
            count(prev.where('prevXp', isGreaterThan: 0)),
          ]).timeout(const Duration(seconds: 15));
          final rank = r[0] + r[1] + 1;
          final (t, change) = closeWeek(tier, rank, r[2] + r[3]);
          nt = t;
          last = {'tier': tier, 'rank': rank, 'change': change};
        }
        final idle = week.difference(old).inDays ~/ 7 - 1; // whole weeks skipped since then
        doc.addAll({'prevWeek': Timestamp.fromDate(old), 'prevTier': tier, 'prevXp': oldXp, 'week': weekTs, 'tier': max(0, nt - idle), 'lastResult': last});
      }
    }
    await ref.set(doc).timeout(const Duration(seconds: 10));
    _leagueWeek = week;
    return doc;
  }

  @override
  Future<LeagueData> league(ApiUser me, int weekXp) => _w(() async {
        _leagueWeek = null; // re-read my row: the week may have rolled over
        final doc = await _syncLeague(me, weekXp);
        final week = weekStartOf(DateTime.now()), tier = (doc['tier'] as num).toInt();
        final q = await _league
            .where('week', isEqualTo: Timestamp.fromDate(week))
            .where('tier', isEqualTo: tier)
            .orderBy('xp', descending: true)
            .limit(30)
            .get()
            .timeout(const Duration(seconds: 15));
        final uid = _me.uid;
        final rows = [
          for (final r in q.docs)
            LeagueEntry('${r.data()['name'] ?? ''}', '${r.data()['avatar'] ?? ''}', (r.data()['xp'] as num?)?.toInt() ?? 0, me: r.id == uid),
        ];
        if (!rows.any((r) => r.me)) rows.add(LeagueEntry(me.displayName, me.avatar, weekXp, me: true));
        final lr = doc['lastResult'];
        return LeagueData(
          tier: tier.clamp(0, maxTier),
          endsAt: week.add(const Duration(days: 7)),
          rows: rows,
          lastResult: lr is Map ? LeagueLastResult((lr['tier'] as num).toInt().clamp(0, maxTier), (lr['rank'] as num).toInt(), '${lr['change']}') : null,
        );
      });
}
