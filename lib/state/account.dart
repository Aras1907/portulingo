import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../net/api.dart';
import '../net/firebase_backend.dart';
import 'app_state.dart';

/// Keys that stay on this device and are never uploaded or overwritten by a restore.
const deviceOnlyKeys = {
  'themeMode', 'soundEnabled', 'hapticsEnabled', 'speakingEnabled', 'listeningEnabled', 'variedVoices',
  'reminderOn', 'reminderMinutes', 'onboarded', 'updateShownAt',
};

/// All synced SharedPreferences entries as JSON-safe values (string lists stay lists).
Map<String, dynamic> syncData(SharedPreferences p) => {
      for (final k in p.getKeys())
        if (!deviceOnlyKeys.contains(k)) k: p.get(k),
    };

/// XP earned in the league week starting at [weekStart] (its UTC date taken as a local day).
int weekXpOf(Map<String, int> daily, DateTime weekStart) {
  var s = 0;
  for (var i = 0; i < 7; i++) {
    s += daily[dayKey(DateTime(weekStart.year, weekStart.month, weekStart.day + i))] ?? 0;
  }
  return s;
}

/// Both sides have progress: the user chooses.
class SyncConflict {
  final Map<String, dynamic> server;
  final int serverXp, serverLessons, localXp, localLessons;
  const SyncConflict(this.server, this.serverXp, this.serverLessons, this.localXp, this.localLessons);
}

class Account extends ChangeNotifier {
  final Backend backend;
  final Duration debounce;
  ApiUser? user;
  SharedPreferences? _p;
  Timer? _timer;
  bool _ready = false; // false until sign-in reconciliation is done, so we never overwrite synced data
  String _lastSent = '';

  Account({Backend? backend, this.debounce = const Duration(seconds: 5)}) : backend = backend ?? FirebaseBackend();

  Providers get providers => backend.providers;
  bool get signedIn => user != null;

  /// Loads the saved session (works offline) and starts watching [app] for changes to sync.
  Future<void> init(SharedPreferences p) async {
    _p = p;
    try {
      user = await backend.restore();
    } catch (_) {
      user = null;
    }
    _ready = false; // a saved session first checks the server: see [resync]
    app.addListener(_onAppChanged);
    notifyListeners();
  }

  Future<void> _setUser(ApiUser u) async {
    user = u;
    notifyListeners();
  }

  Future<void> _start(ApiUser u) async {
    _ready = false;
    _lastSent = '';
    await _setUser(u);
    app.update(() => app.name = u.displayName); // the account name is the profile name
  }

  void _clear() {
    _timer?.cancel();
    _timer = null;
    user = null;
    _ready = false;
  }

  /// Runs a signed-in call; a revoked or expired session signs the user out locally.
  Future<T> _auth<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on ApiException catch (e) {
      if (e.code == 'unauthorized') {
        _clear();
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> register(String email, String password, String displayName) async =>
      _start(await backend.register(email.trim(), password, displayName.trim()));

  Future<void> login(String email, String password) async => _start(await backend.login(email.trim(), password));

  Future<void> resetPassword(String email) => backend.resetPassword(email.trim());

  Future<void> sendVerification() => _auth(backend.sendVerification);

  /// True once the user has opened the confirmation link.
  Future<bool> refreshVerified() async {
    if (!await _auth(backend.checkVerified)) return false;
    final u = user;
    if (u != null) await _setUser(ApiUser(u.id, u.email, u.displayName, u.avatar, hasPassword: u.hasPassword, providers: u.providers));
    return true;
  }

  /// Returns false if the user cancelled. Throws [ApiException] on failure.
  Future<bool> signInWithGoogle() => _social(backend.google);
  Future<bool> signInWithApple() => _social(backend.apple);

  Future<bool> _social(Future<ApiUser?> Function() f) async {
    final u = await f();
    if (u == null) return false;
    await _start(u);
    return true;
  }

  /// Local progress stays on the device.
  Future<void> signOut() async {
    if (signedIn) await flush();
    try {
      await backend.signOut();
    } catch (_) {
      // signed out locally either way
    }
    _clear();
    notifyListeners();
  }

  Future<void> updateProfile({String? displayName, String? avatar}) async {
    final u = await _auth(() => backend.updateMe(user!, displayName: displayName, avatar: avatar));
    await _setUser(u);
    if (displayName != null) app.update(() => app.name = u.displayName);
  }

  Future<void> changePassword(String? current, String next) async {
    await _auth(() => backend.changePassword(current, next));
    final u = user!;
    if (!u.hasPassword) {
      await _setUser(ApiUser(u.id, u.email, u.displayName, u.avatar, hasPassword: true, verified: u.verified, providers: {...u.providers, 'password'}.toList()));
    }
  }

  Future<void> deleteAccount(String? password) async {
    await _auth(() => backend.deleteMe(password));
    _clear();
    notifyListeners();
  }

  // ---------- progress sync ----------

  bool get _hasLocalProgress => app.xp > 0 || app.completed.isNotEmpty;

  /// Call right after sign-in. Null means handled (nothing to do, auto-restored, or uploaded);
  /// otherwise ask the user and call [resolve].
  Future<SyncConflict?> reconcile() async {
    final data = await _auth(backend.getProgress);
    if (data == null) {
      _ready = true;
      await flush();
      return null;
    }
    if (!_hasLocalProgress) {
      await restore(data);
      return null;
    }
    final c = SyncConflict(data, (data['xp'] as num?)?.toInt() ?? 0, (data['done'] as List?)?.length ?? 0, app.xp, app.completed.length);
    // One side is ahead on both counts (the usual case with two devices): take it without asking.
    if (c.serverXp >= c.localXp && c.serverLessons >= c.localLessons && (c.serverXp, c.serverLessons) != (c.localXp, c.localLessons)) {
      await restore(data);
      return null;
    }
    if (c.serverXp <= c.localXp && c.serverLessons <= c.localLessons) {
      _ready = true;
      await flush();
      return null;
    }
    return c;
  }

  bool get ready => _ready;

  /// For a session that was already signed in (app start, back from the background): pauses uploads
  /// and checks the server first, so this device never overwrites newer progress from another one.
  /// If it fails (offline), uploads stay paused until the next resync.
  Future<SyncConflict?> resync() async {
    if (!signedIn) return null;
    _timer?.cancel();
    _timer = null;
    _ready = false;
    return reconcile();
  }

  Future<void> resolve(SyncConflict c, {required bool useServer}) async {
    if (useServer) {
      await restore(c.server);
    } else {
      _ready = true;
      await flush();
    }
  }

  Future<void> restore(Map<String, dynamic> data) async {
    final p = _p!;
    for (final k in p.getKeys().toList()) {
      if (!deviceOnlyKeys.contains(k)) await p.remove(k);
    }
    for (final e in data.entries) {
      final v = e.value;
      if (deviceOnlyKeys.contains(e.key)) continue;
      if (v is bool) {
        await p.setBool(e.key, v);
      } else if (v is int) {
        await p.setInt(e.key, v);
      } else if (v is double) {
        await p.setDouble(e.key, v);
      } else if (v is String) {
        await p.setString(e.key, v);
      } else if (v is List) {
        await p.setStringList(e.key, [for (final x in v) '$x']);
      }
    }
    app.reload();
    _ready = true;
    _lastSent = jsonEncode(syncData(p));
  }

  void _onAppChanged() {
    if (signedIn && _ready) _timer ??= Timer(debounce, flush);
  }

  /// Uploads now (debounce expiry, app pause, sign-out). Failures are silent; the next change retries.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    final p = _p;
    if (!signedIn || !_ready || p == null) return;
    final data = syncData(p), enc = jsonEncode(data);
    if (enc == _lastSent) return;
    try {
      await _auth(() => backend.putProgress(data, app.xp));
      _lastSent = enc;
    } on ApiException {
      return; // offline: retried on the next change
    }
    try {
      await backend.syncLeague(user!, _weekXp);
    } on ApiException {
      // offline or rate limited: retried on the next change
    }
  }

  int get _weekXp => weekXpOf(app.daily, weekStartOf(DateTime.now()));

  Future<LeagueData> league() async {
    await flush();
    return _auth(() => backend.league(user!, _weekXp));
  }
}

Account account = Account();
