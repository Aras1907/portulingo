import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../net/api.dart';
import 'app_state.dart';

/// Keys that stay on this device and are never uploaded or overwritten by a restore.
const deviceOnlyKeys = {
  'themeMode', 'soundEnabled', 'hapticsEnabled', 'speakingEnabled', 'listeningEnabled',
  'reminderOn', 'reminderMinutes', 'onboarded',
};

/// All synced SharedPreferences entries as JSON-safe values (string lists stay lists).
Map<String, dynamic> syncData(SharedPreferences p) => {
      for (final k in p.getKeys())
        if (!deviceOnlyKeys.contains(k)) k: p.get(k),
    };

abstract class TokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureTokenStore implements TokenStore {
  final _s = const FlutterSecureStorage();
  @override
  Future<String?> read(String key) async {
    try {
      return await _s.read(key: key);
    } catch (_) {
      return null; // unreadable keystore: behave as signed out
    }
  }

  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

class MemoryTokenStore implements TokenStore {
  final m = <String, String>{};
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> write(String key, String value) async => m[key] = value;
  @override
  Future<void> delete(String key) async => m.remove(key);
}

/// Both sides have progress: the user chooses.
class SyncConflict {
  final Map<String, dynamic> server;
  final int serverXp, serverLessons, localXp, localLessons;
  const SyncConflict(this.server, this.serverXp, this.serverLessons, this.localXp, this.localLessons);
}

/// Thin seam over the Google/Apple plugins so tests never touch platform channels.
/// Both return null when the user cancels.
abstract class SocialAuth {
  Future<String?> googleIdToken(String serverClientId);
  Future<({String token, String? name})?> appleIdentity(String serviceId, String redirectUri);
}

class PluginSocialAuth implements SocialAuth {
  bool _init = false;
  @override
  Future<String?> googleIdToken(String serverClientId) async {
    try {
      if (!_init) {
        await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
        _init = true;
      }
      final t = (await GoogleSignIn.instance.authenticate()).authentication.idToken;
      if (t == null) throw const ApiException('social_failed', '');
      return t;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw const ApiException('social_failed', 'Google sign-in did not work. Please try again.');
    }
  }

  @override
  Future<({String token, String? name})?> appleIdentity(String serviceId, String redirectUri) async {
    try {
      final c = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
        webAuthenticationOptions: WebAuthenticationOptions(clientId: serviceId, redirectUri: Uri.parse(redirectUri)),
      );
      final t = c.identityToken;
      if (t == null) throw const ApiException('social_failed', '');
      final n = [c.givenName, c.familyName].whereType<String>().join(' ').trim();
      return (token: t, name: n.isEmpty ? null : n);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw const ApiException('social_failed', 'Apple sign-in did not work. Please try again.');
    }
  }
}

class Account extends ChangeNotifier {
  final Api api;
  final TokenStore store;
  final Duration debounce;
  ApiUser? user;
  SharedPreferences? _p;
  Timer? _timer;
  bool _ready = false; // false until sign-in reconciliation is done, so we never overwrite server data
  String _lastSent = '';

  final SocialAuth social;
  Providers? providers; // null until fetched, or when the server is unreachable (social buttons stay hidden)
  bool _providersTried = false;

  Account({Api? api, TokenStore? store, SocialAuth? social, this.debounce = const Duration(seconds: 5)})
      : api = api ?? Api(),
        store = store ?? SecureTokenStore(),
        social = social ?? PluginSocialAuth();

  /// Fetched once per app start; failures leave [providers] null.
  Future<void> loadProviders() async {
    if (_providersTried) return;
    _providersTried = true;
    try {
      providers = await api.providers();
    } catch (_) {
      providers = null;
    }
    notifyListeners();
  }

  bool get signedIn => user != null;

  /// Loads the saved session (works offline) and starts watching [app] for changes to sync.
  Future<void> init(SharedPreferences p) async {
    _p = p;
    final t = await store.read('token'), u = await store.read('user');
    if (t != null && u != null) {
      try {
        user = ApiUser.fromJson(jsonDecode(u) as Map<String, dynamic>);
        api.token = t;
        _ready = true;
      } catch (_) {
        await _clear();
      }
    }
    app.addListener(_onAppChanged);
    notifyListeners();
    if (signedIn) unawaited(_verify());
  }

  Future<void> _verify() async {
    try {
      await _setUser(await api.me());
    } on ApiException catch (e) {
      if (e.code == 'unauthorized') await _expire();
    }
  }

  Future<void> _setUser(ApiUser u) async {
    user = u;
    await store.write('user', jsonEncode(u.toJson()));
    notifyListeners();
  }

  Future<void> _start(String token, ApiUser u) async {
    api.token = token;
    await store.write('token', token);
    _ready = false;
    _lastSent = '';
    await _setUser(u);
  }

  Future<void> _clear() async {
    _timer?.cancel();
    _timer = null;
    api.token = null;
    user = null;
    _ready = false;
    await store.delete('token');
    await store.delete('user');
  }

  Future<void> _expire() async {
    await _clear();
    notifyListeners();
  }

  /// Runs an authenticated call; a revoked/expired token signs the user out locally.
  Future<T> _auth<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on ApiException catch (e) {
      if (e.code == 'unauthorized') await _expire();
      rethrow;
    }
  }

  Future<void> register(String email, String password, String displayName) async {
    final r = await api.register(email.trim(), password, displayName.trim());
    await _start(r.$1, r.$2);
    app.update(() => app.name = r.$2.displayName); // the account name is the profile name
  }

  Future<void> login(String email, String password) async {
    final r = await api.login(email.trim(), password);
    await _start(r.$1, r.$2);
    app.update(() => app.name = r.$2.displayName); // the account name is the profile name
  }

  /// Returns false if the user cancelled. Throws [ApiException] on failure.
  Future<bool> signInWithGoogle() async {
    final id = providers?.googleClientId;
    if (id == null) throw const ApiException('not_found', '');
    final t = await social.googleIdToken(id);
    if (t == null) return false;
    final r = await api.google(t);
    await _start(r.$1, r.$2);
    app.update(() => app.name = r.$2.displayName);
    return true;
  }

  Future<bool> signInWithApple() async {
    final p = providers;
    if (p == null || !p.apple) throw const ApiException('not_found', '');
    final c = await social.appleIdentity(p.appleServiceId!, p.appleRedirectUri!);
    if (c == null) return false;
    final r = await api.apple(c.token, displayName: c.name);
    await _start(r.$1, r.$2);
    app.update(() => app.name = r.$2.displayName);
    return true;
  }

  /// Local progress stays on the device.
  Future<void> signOut() async {
    if (signedIn) {
      await flush();
      try {
        await api.logout();
      } on ApiException {
        // token is dropped locally either way
      }
    }
    await _clear();
    notifyListeners();
  }

  Future<void> updateProfile({String? displayName, String? avatar}) async {
    final u = await _auth(() => api.updateMe(displayName: displayName, avatar: avatar));
    await _setUser(u);
    if (displayName != null) app.update(() => app.name = u.displayName);
  }

  Future<void> changePassword(String? current, String next) async {
    final t = await _auth(() => api.changePassword(current, next));
    api.token = t;
    await store.write('token', t);
    if (user != null && !user!.hasPassword) {
      final u = user!;
      await _setUser(ApiUser(u.id, u.email, u.displayName, u.avatar, hasPassword: true, providers: {...u.providers, 'password'}.toList()));
    }
  }

  Future<void> deleteAccount(String? password) async {
    await _auth(() => api.deleteMe(password));
    await _clear();
    notifyListeners();
  }

  // ---------- progress sync ----------

  bool get _hasLocalProgress => app.xp > 0 || app.completed.isNotEmpty;

  /// Call right after sign-in. Null means handled (nothing to do, auto-restored, or uploaded);
  /// otherwise ask the user and call [resolve].
  Future<SyncConflict?> reconcile() async {
    final r = await _auth(api.getProgress);
    final data = r.data;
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
    if (c.serverXp == c.localXp && c.serverLessons == c.localLessons) {
      _ready = true;
      return null;
    }
    return c;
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
      await _auth(() => api.putProgress(data, app.xp));
      _lastSent = enc;
    } on ApiException {
      // offline or rate limited: retried on the next change
    }
  }

  Future<LeagueData> league() async {
    await flush();
    return _auth(api.league);
  }
}

Account account = Account();
