import '../state/league.dart';

class ApiUser {
  final String id, email, displayName, avatar;
  final bool hasPassword, verified; // verified: the email address was confirmed
  final List<String> providers; // 'password' | 'google' | 'apple'
  const ApiUser(this.id, this.email, this.displayName, this.avatar, {this.hasPassword = true, this.verified = true, this.providers = const ['password']});
}

/// Which social sign-in buttons to show.
class Providers {
  final bool google, apple;
  const Providers({this.google = false, this.apple = false});
}

/// Error codes the UI understands, plus `network` for offline / timed out.
class ApiException implements Exception {
  final String code, message;
  final int? retryAfter;
  const ApiException(this.code, this.message, {this.retryAfter});
  bool get isNetwork => code == 'network';
  @override
  String toString() => 'ApiException($code): $message';

  /// What the user sees; never shows raw backend text for codes we know.
  String get friendly => switch (code) {
        'network' => "Can't reach the server. Check your connection. You can keep learning offline.",
        'invalid_input' => message.isEmpty ? 'Please check what you typed.' : message,
        'unauthorized' => 'Wrong email or password, or your session expired. Please sign in again.',
        'wrong_password' => 'That password is not correct.',
        'email_taken' => 'There is already an account with this email. Try signing in.',
        'rate_limited' => 'Too many tries. Wait ${retryAfter ?? 60} seconds and try again.',
        'recent_login' => 'For your safety, sign out, sign in again and then try once more.',
        'not_found' => 'Not found.',
        'social_failed' => message.isEmpty ? 'Sign-in did not work. Please try again.' : message,
        _ => 'The server had a problem. Please try again in a moment.',
      };
}

/// Everything the app needs from the account backend (Firebase in the app, a fake in tests).
/// Failures throw [ApiException]. Social sign-in returns null when the user cancels.
abstract class Backend {
  Providers get providers;
  Future<ApiUser?> restore(); // the saved session, works offline
  Future<ApiUser> register(String email, String password, String displayName);
  Future<ApiUser> login(String email, String password);
  Future<void> resetPassword(String email);
  Future<void> sendVerification(); // emails a link that confirms the signed-in user's address
  Future<bool> checkVerified(); // re-reads whether that link was opened
  Future<ApiUser?> google();
  Future<ApiUser?> apple();
  Future<void> signOut();
  Future<ApiUser> updateMe(ApiUser me, {String? displayName, String? avatar});
  Future<void> changePassword(String? current, String next); // current null: first password
  Future<void> deleteMe(String? password); // null: password-less, re-confirms with the provider
  Future<Map<String, dynamic>?> getProgress();
  Future<void> putProgress(Map<String, dynamic> data, int totalXp);
  Future<void> syncLeague(ApiUser me, int weekXp); // keeps my league row current
  Future<LeagueData> league(ApiUser me, int weekXp);
}
