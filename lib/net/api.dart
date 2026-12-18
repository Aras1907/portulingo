import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../state/league.dart';

const String apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8080');

class ApiUser {
  final String id, email, displayName, avatar;
  const ApiUser(this.id, this.email, this.displayName, this.avatar);
  factory ApiUser.fromJson(Map<String, dynamic> j) =>
      ApiUser('${j['id']}', '${j['email']}', '${j['displayName']}', '${j['avatar'] ?? ''}');
  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'displayName': displayName, 'avatar': avatar};
}

/// Server error codes from the API spec, plus `network` for unreachable / timed out / unreadable replies.
class ApiException implements Exception {
  final String code, message;
  final int status;
  final int? retryAfter;
  const ApiException(this.code, this.message, {this.status = 0, this.retryAfter});
  bool get isNetwork => code == 'network';
  @override
  String toString() => 'ApiException($code, $status): $message';

  /// What the user sees; never shows raw server text for codes we know.
  String get friendly => switch (code) {
        'network' => "Can't reach the server. Check your connection. You can keep learning offline.",
        'invalid_input' => message.isEmpty ? 'Please check what you typed.' : message,
        'unauthorized' => 'Wrong email or password, or your session expired. Please sign in again.',
        'wrong_password' => 'That password is not correct.',
        'email_taken' => 'There is already an account with this email. Try signing in.',
        'rate_limited' => 'Too many tries. Wait ${retryAfter ?? 60} seconds and try again.',
        'payload_too_large' => 'Your progress is too large to sync.',
        'not_found' => 'Not found.',
        _ => 'The server had a problem. Please try again in a moment.',
      };
}

class Api {
  final http.Client client;
  final String base;
  final Duration timeout;
  String? token;
  Api({http.Client? client, String? base, this.timeout = const Duration(seconds: 12)})
      : client = client ?? http.Client(),
        base = (base ?? apiUrl).replaceFirst(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>?> _call(String method, String path, {Map<String, dynamic>? body, bool auth = true}) async {
    final req = http.Request(method, Uri.parse('$base$path'))..headers['Accept'] = 'application/json';
    if (auth && token != null) req.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json; charset=utf-8';
      req.body = jsonEncode(body);
    }
    final http.Response res;
    try {
      res = await http.Response.fromStream(await client.send(req).timeout(timeout)).timeout(timeout);
    } on TimeoutException {
      throw const ApiException('network', 'timeout');
    } on SocketException {
      throw const ApiException('network', 'unreachable');
    } on http.ClientException {
      throw const ApiException('network', 'unreachable');
    }
    Map<String, dynamic>? json;
    if (res.bodyBytes.isNotEmpty) {
      try {
        final d = jsonDecode(utf8.decode(res.bodyBytes));
        if (d is Map<String, dynamic>) json = d;
      } on FormatException {
        // handled below as a server error
      }
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (json == null && res.statusCode != 204) throw ApiException('server_error', 'bad reply', status: res.statusCode);
      return json;
    }
    final code = json?['error'];
    throw ApiException(code is String ? code : 'server_error', '${json?['message'] ?? ''}',
        status: res.statusCode, retryAfter: int.tryParse(res.headers['retry-after'] ?? ''));
  }

  Future<bool> health() async => (await _call('GET', '/v1/health', auth: false))?['ok'] == true;

  Future<(String, ApiUser)> register(String email, String password, String displayName) async {
    final j = (await _call('POST', '/v1/auth/register', auth: false, body: {'email': email, 'password': password, 'displayName': displayName}))!;
    return ('${j['token']}', ApiUser.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<(String, ApiUser)> login(String email, String password) async {
    final j = (await _call('POST', '/v1/auth/login', auth: false, body: {'email': email, 'password': password}))!;
    return ('${j['token']}', ApiUser.fromJson(j['user'] as Map<String, dynamic>));
  }

  Future<void> logout() => _call('POST', '/v1/auth/logout');

  Future<ApiUser> me() async => ApiUser.fromJson((await _call('GET', '/v1/me'))!['user'] as Map<String, dynamic>);

  Future<ApiUser> updateMe({String? displayName, String? avatar}) async => ApiUser.fromJson(
      (await _call('PATCH', '/v1/me', body: {'displayName': ?displayName, 'avatar': ?avatar}))!['user'] as Map<String, dynamic>);

  /// Returns the new token (all other sessions are revoked by the server).
  Future<String> changePassword(String current, String next) async =>
      '${(await _call('POST', '/v1/me/password', body: {'currentPassword': current, 'newPassword': next}))!['token']}';

  Future<void> deleteMe(String password) => _call('DELETE', '/v1/me', body: {'password': password});

  Future<({Map<String, dynamic>? data, String? updatedAt})> getProgress() async {
    final j = (await _call('GET', '/v1/progress'))!;
    return (data: j['data'] as Map<String, dynamic>?, updatedAt: j['updatedAt'] as String?);
  }

  Future<void> putProgress(Map<String, dynamic> data, int totalXp) => _call('PUT', '/v1/progress', body: {'data': data, 'totalXp': totalXp});

  Future<LeagueData> league() async => LeagueData.fromJson((await _call('GET', '/v1/league'))!);
}
