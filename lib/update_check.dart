import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Keep in step with `version:` in pubspec.yaml (test/update_check_test.dart checks it).
const appVersion = '2.12.0';
const _latestUrl = 'https://api.github.com/repos/Aras1907/portulingo/releases/latest';
const _shownKey = 'updateShownAt';
const nagEvery = Duration(days: 7);

/// True when [latest] (e.g. "v2.3.1") is a higher version than [current] ("2.3.0").
bool isNewer(String latest, String current) {
  List<int> parts(String v) => [for (final x in v.replaceFirst(RegExp(r'^v'), '').split('+').first.split('.')) int.tryParse(x) ?? 0];
  final a = parts(latest), b = parts(current);
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

/// The update notice is shown at most once every [nagEvery].
bool updateNoticeDue(SharedPreferences p, DateTime now) {
  final last = p.getInt(_shownKey);
  return last == null || now.difference(DateTime.fromMillisecondsSinceEpoch(last)) >= nagEvery;
}

void markUpdateNoticeShown(SharedPreferences p, DateTime now) => p.setInt(_shownKey, now.millisecondsSinceEpoch);

/// A published release: its page, and the APK with its size and checksum when it has one.
typedef Release = ({String version, String url, String? apkUrl, int? apkSize, String? sha256});

/// The newest published release if it is newer than this app, else null. Never throws.
Future<Release?> newerRelease({http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final r = await c.get(Uri.parse(_latestUrl), headers: {'Accept': 'application/vnd.github+json'}).timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final tag = j['tag_name'] as String?, url = j['html_url'] as String?;
    if (tag == null || url == null || !isNewer(tag, appVersion)) return null;
    Map<String, dynamic>? apk;
    for (final a in (j['assets'] as List? ?? const [])) {
      if (a is Map<String, dynamic> && '${a['name']}'.endsWith('.apk')) apk = a;
    }
    final digest = apk?['digest'] as String?;
    return (
      version: tag.replaceFirst(RegExp(r'^v'), ''),
      url: url,
      apkUrl: apk?['browser_download_url'] as String?,
      apkSize: apk?['size'] as int?,
      sha256: digest != null && digest.startsWith('sha256:') ? digest.substring(7) : null,
    );
  } catch (_) {
    return null; // offline, rate-limited or odd data: just try again next time
  } finally {
    if (client == null) c.close();
  }
}
