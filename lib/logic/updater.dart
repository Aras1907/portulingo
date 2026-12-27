import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../update_check.dart';

const _channel = MethodChannel('portulingo/update');

/// Play installs are updated by Play; everything else (GitHub, Obtainium, sideload) from GitHub.
Future<bool> installedFromPlay() async {
  try {
    return await _channel.invokeMethod<String>('installer') == 'com.android.vending';
  } catch (_) {
    return false;
  }
}

/// Downloads the release APK into [dir] and checks it is complete and unaltered.
/// Android additionally refuses to install it unless it is signed with this app's key.
Future<File> downloadApk(Release release, Directory dir, {http.Client? client, void Function(double)? onProgress}) async {
  final url = Uri.parse(release.apkUrl!);
  if (url.scheme != 'https') throw const HttpException('not an https download');
  await dir.create(recursive: true);
  final file = File('${dir.path}/portulingo-update.apk');
  final c = client ?? http.Client();
  try {
    final response = await c.send(http.Request('GET', url)).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) throw HttpException('download failed (${response.statusCode})');
    final total = release.apkSize ?? response.contentLength ?? 0;
    final sink = file.openWrite();
    Digest? digest;
    final hash = sha256.startChunkedConversion(ChunkedSink((d) => digest = d));
    var got = 0;
    try {
      await for (final chunk in response.stream.timeout(const Duration(seconds: 30))) {
        sink.add(chunk);
        hash.add(chunk);
        got += chunk.length;
        if (total > 0) onProgress?.call((got / total).clamp(0.0, 1.0));
      }
    } finally {
      await sink.close();
      hash.close();
    }
    if ((release.apkSize != null && got != release.apkSize) || (release.sha256 != null && '$digest' != release.sha256)) {
      await file.delete();
      throw const HttpException('the download was damaged');
    }
    return file;
  } finally {
    if (client == null) c.close();
  }
}

class ChunkedSink implements Sink<Digest> {
  ChunkedSink(this.done);
  final void Function(Digest) done;
  @override
  void add(Digest data) => done(data);
  @override
  void close() {}
}

/// Hands the APK to Android's installer. False when the user first has to allow this app to
/// install apps (the settings page for that has been opened).
Future<bool> installApk(File apk) async => await _channel.invokeMethod<bool>('install', {'path': apk.path}) ?? false;
