import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:portulingo/update_check.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('appVersion matches pubspec.yaml', () {
    final v = RegExp(r'^version:\s*([\d.]+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
    expect(appVersion, v);
  });

  test('version comparison', () {
    expect(isNewer('v2.3.1', '2.3.0'), isTrue);
    expect(isNewer('v3.0.0', '2.9.9'), isTrue);
    expect(isNewer('2.10.0', '2.9.0'), isTrue);
    expect(isNewer('v2.3.0', '2.3.0'), isFalse);
    expect(isNewer('v2.2.1', '2.3.0'), isFalse);
    expect(isNewer('nonsense', '2.3.0'), isFalse);
  });

  test('notice shows at most once a week', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final t = DateTime(2026, 12, 18);
    expect(updateNoticeDue(p, t), isTrue);
    markUpdateNoticeShown(p, t);
    expect(updateNoticeDue(p, t.add(const Duration(days: 6))), isFalse);
    expect(updateNoticeDue(p, t.add(const Duration(days: 7))), isTrue);
  });

  test('reads the latest release and never throws', () async {
    MockClient reply(int code, String body) => MockClient((_) async => http.Response(body, code));
    final r = await newerRelease(client: reply(200, '{"tag_name":"v9.0.0","html_url":"https://x/r"}'));
    expect(r?.version, '9.0.0');
    expect(r?.url, 'https://x/r');
    expect(await newerRelease(client: reply(200, '{"tag_name":"v$appVersion","html_url":"https://x"}')), isNull);
    expect(await newerRelease(client: reply(403, 'rate limited')), isNull);
    expect(await newerRelease(client: reply(200, 'not json')), isNull);
    expect(await newerRelease(client: MockClient((_) => throw const SocketException('offline'))), isNull);
  });
}
