import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:portulingo/logic/updater.dart';
import 'package:portulingo/theme.dart';
import 'package:portulingo/update_check.dart';
import 'package:portulingo/widgets/update_sheet.dart';

void main() {
  final bytes = utf8.encode('a pretend apk');
  Release release({String? sum, int? size}) => (version: '9.0.0', url: 'https://x/r', apkUrl: 'https://x/a.apk', apkSize: size ?? bytes.length, sha256: sum ?? '${sha256.convert(bytes)}');
  MockClient server([int code = 200]) => MockClient((_) async => http.Response.bytes(bytes, code));

  test('the release names its APK, size and checksum', () async {
    final body = jsonEncode({
      'tag_name': 'v9.0.0',
      'html_url': 'https://x/r',
      'assets': [
        {'name': 'notes.txt'},
        {'name': 'portulingo-9.0.0.apk', 'browser_download_url': 'https://x/a.apk', 'size': 5, 'digest': 'sha256:ab'},
      ],
    });
    final r = await newerRelease(client: MockClient((_) async => http.Response(body, 200)));
    expect((r?.apkUrl, r?.apkSize, r?.sha256), ('https://x/a.apk', 5, 'ab'));
  });

  test('a download is kept only when it is complete and unaltered', () async {
    final dir = await Directory.systemTemp.createTemp('upd');
    addTearDown(() => dir.delete(recursive: true));
    var last = 0.0;
    final file = await downloadApk(release(), dir, client: server(), onProgress: (p) => last = p);
    expect(await file.readAsBytes(), bytes);
    expect(last, 1);
    for (final bad in [release(sum: 'ff'), release(size: 999)]) {
      await expectLater(downloadApk(bad, dir, client: server()), throwsA(isA<HttpException>()));
      expect(await file.exists(), isFalse);
    }
    await expectLater(downloadApk(release(), dir, client: server(404)), throwsA(isA<HttpException>()));
  });

  testWidgets('the update sheet offers the new version', (t) async {
    await t.pumpWidget(MaterialApp(theme: buildTheme(false), home: Scaffold(body: UpdateSheet(release: release()))));
    expect(find.textContaining('9.0.0 is out'), findsOneWidget);
    expect(find.text('UPDATE'), findsOneWidget);
    expect(find.text('LATER'), findsOneWidget);
  });
}
