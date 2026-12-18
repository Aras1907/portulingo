import 'package:flutter/material.dart';
import '../net/api.dart';
import '../state/account.dart';
import 'settings.dart' show openLink, privacyUrl;
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _nameRe = RegExp(r'^[\p{L}\p{N} ._-]+$', unicode: true);

String? validateEmail(String v) => v.trim().isEmpty || v.trim().length > 254 || !_emailRe.hasMatch(v.trim()) ? 'Enter a valid email address.' : null;
String? validatePassword(String v) => v.length < 8 || v.length > 128 ? 'Use 8 to 128 characters.' : null;
String? validateName(String v) {
  final t = v.trim();
  if (t.length < 2 || t.length > 24) return 'Use 2 to 24 characters.';
  return _nameRe.hasMatch(t) ? null : 'Letters, numbers, spaces and . _ - only.';
}

/// After a successful sign-in: restore, upload or ask which progress to keep.
/// [resync]: an already signed-in session catching up with the server; quiet when offline.
Future<void> finishSignIn(BuildContext context, {bool resync = false}) async {
  SyncConflict? c;
  try {
    c = resync ? await account.resync() : await account.reconcile();
  } on ApiException catch (e) {
    if (context.mounted && !resync) toast(context, e.friendly);
    return;
  }
  if (c == null || !context.mounted) return;
  final conflict = c;
  Widget opt(String title, int xp, int lessons, bool server) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Chunky.outline(
          width: double.infinity,
          onTap: () => Navigator.pop(context, server),
          child: Column(children: [
            Text(title, style: ts(17)),
            Text('$xp XP · $lessons lessons', style: ts(14, color: C.sub, w: FontWeight.w700)),
          ]),
        ),
      );
  final useServer = await showSheet<bool>(
    context,
    (_) => Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Which progress do you want to keep?', textAlign: TextAlign.center, style: ts(22)),
      const SizedBox(height: 6),
      Text('Your account and this device both have progress. The one you do not pick is replaced.', textAlign: TextAlign.center, style: ts(14, color: C.sub, w: FontWeight.w700)),
      const SizedBox(height: 16),
      opt('Saved on my account', conflict.serverXp, conflict.serverLessons, true),
      opt('On this device', conflict.localXp, conflict.localLessons, false),
    ]),
  );
  // Dismissed sheet: keep the device as is and do not touch the account until the next choice.
  if (useServer != null) await account.resolve(conflict, useServer: useServer);
}

/// "Continue with Google/Apple" buttons; Apple shows only when turned on (APPLE_SIGNIN).
class SocialButtons extends StatefulWidget {
  final VoidCallback onSignedIn;
  final bool dividerAbove;
  const SocialButtons({super.key, required this.onSignedIn, this.dividerAbove = false});
  @override
  State<SocialButtons> createState() => _SocialButtonsState();
}

class _SocialButtonsState extends State<SocialButtons> {
  bool busy = false;

  Future<void> _go(Future<bool> Function() f) async {
    setState(() => busy = true);
    try {
      if (await f()) {
        if (!mounted) return;
        await finishSignIn(context);
        widget.onSignedIn();
      }
    } on ApiException catch (e) {
      if (mounted) toast(context, e.friendly);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _btn(String label, Widget mark, Color bg, Color edge, Color fg, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Chunky(
          onTap: busy ? null : f,
          color: bg,
          edge: edge,
          width: double.infinity,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            mark,
            const SizedBox(width: 10),
            Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: ts(16, color: fg)))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: account,
        builder: (_, _) {
          final p = account.providers;
          if (!p.google && !p.apple) return const SizedBox.shrink();
          return Column(children: [
            if (widget.dividerAbove) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('or', style: ts(14, color: C.sub))),
            if (p.google)
              _btn('Continue with Google', Text('G', style: ts(22, color: const Color(0xFF4285F4))), Colors.white, const Color(0xFFDADCE0), const Color(0xFF1F1F1F), // white in both themes, so fixed dark text
                  () => _go(account.signInWithGoogle)),
            if (p.apple)
              _btn('Continue with Apple', const Icon(Icons.apple, color: Colors.white), Colors.black, const Color(0xFF333333), Colors.white,
                  () => _go(account.signInWithApple)),
          ]);
        },
      );
}

class AuthScreen extends StatefulWidget {
  final bool signIn;
  const AuthScreen({super.key, this.signIn = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool signIn = widget.signIn;
  final email = TextEditingController(), pass = TextEditingController();
  late final name = TextEditingController(text: app.name == 'Aprendiz' ? '' : app.name);
  bool show = false, busy = false, tried = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    name.dispose();
    super.dispose();
  }

  String? get _emailErr => tried ? validateEmail(email.text) : null;
  String? get _passErr => tried ? (signIn ? (pass.text.isEmpty ? 'Enter your password.' : null) : validatePassword(pass.text)) : null;
  String? get _nameErr => tried && !signIn ? validateName(name.text) : null;

  Future<void> _submit() async {
    setState(() { tried = true; error = null; });
    if (validateEmail(email.text) != null || (signIn ? pass.text.isEmpty : validatePassword(pass.text) != null) || (!signIn && validateName(name.text) != null)) return;
    setState(() => busy = true);
    try {
      if (signIn) {
        await account.login(email.text, pass.text);
      } else {
        await account.register(email.text, pass.text, name.text);
        if (mounted) toast(context, 'Account created. We emailed you a link to confirm your address.');
      }
      if (!mounted) return;
      await finishSignIn(context);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() { error = e.friendly; busy = false; });
    }
  }

  Future<void> _forgot() async {
    final bad = validateEmail(email.text);
    if (bad != null) return setState(() { tried = true; error = 'Type your email above first.'; });
    setState(() { busy = true; error = null; });
    try {
      await account.resetPassword(email.text);
      if (mounted) toast(context, 'If that email has an account, a reset link is on its way.');
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.friendly);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, {String? err, bool obscure = false, TextInputType? type, Widget? suffix, int? max, List<String>? hints}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: c, obscureText: obscure, keyboardType: type, maxLength: max, enabled: !busy, style: ts(17), autofillHints: hints,
          onChanged: (_) => tried ? setState(() {}) : null,
          decoration: InputDecoration(labelText: label, errorText: err, suffixIcon: suffix, counterText: '', border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text(signIn ? 'Sign in' : 'Create account', style: ts(22))),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
            Text(signIn ? 'Welcome back! Sign in to get your progress and join the leagues.' : 'A free account saves your progress and lets you compete in weekly leagues. You can keep using the app without one.',
                style: ts(15, color: C.sub, w: FontWeight.w700, h: 1.4)),
            const SizedBox(height: 18),
            if (!signIn) _field(name, 'Display name', err: _nameErr, max: 24, hints: const [AutofillHints.nickname]),
            _field(email, 'Email', err: _emailErr, type: TextInputType.emailAddress, hints: const [AutofillHints.email]),
            _field(pass, 'Password', err: _passErr, obscure: !show, max: 128, hints: [signIn ? AutofillHints.password : AutofillHints.newPassword],
                suffix: IconButton(icon: Icon(show ? Icons.visibility_off_rounded : Icons.visibility_rounded), onPressed: () => setState(() => show = !show))),
            if (error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: C.redL, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.red, width: 2)),
                child: Text(error!, style: ts(14, color: C.red, w: FontWeight.w700)),
              ),
            BigButton(busy ? 'PLEASE WAIT...' : signIn ? 'SIGN IN' : 'CREATE ACCOUNT', onTap: busy ? null : _submit),
            if (signIn)
              Center(child: TextButton(onPressed: busy ? null : _forgot, child: Text('FORGOT PASSWORD?', style: ts(14, color: C.blue)))),
            const SizedBox(height: 8),
            SocialButtons(dividerAbove: true, onSignedIn: () => mounted ? Navigator.pop(context, true) : null),
            Center(
              child: TextButton(
                onPressed: () => openLink(privacyUrl),
                child: Text('How we handle your data: Privacy policy', style: ts(13, color: C.sub)),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: busy ? null : () => setState(() { signIn = !signIn; error = null; tried = false; }),
                child: Text(signIn ? 'NEW HERE? CREATE ACCOUNT' : 'I ALREADY HAVE AN ACCOUNT', style: ts(14, color: C.blue)),
              ),
            ),
          ]),
        ),
      );
}
