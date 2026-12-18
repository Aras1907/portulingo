import 'package:flutter/material.dart';
import '../net/api.dart';
import '../state/account.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import 'auth.dart';

const _avatars = ['🐓', '🦊', '🐙', '🦉', '🐢', '🦄', '🐼', '🦁', '🐸', '🐧', '🦋', '🐝', '🐳', '🐯', '🦔', '🐶', '🐱', '🦜', '🐬', '🌻'];

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  /// Sheet with fields and one action; shows API errors inline and closes on success.
  void _form(BuildContext context, String title, String hint, List<(String, bool, TextEditingController)> fields, String action,
      Future<void> Function() run, {String? Function()? check, bool danger = false, VoidCallback? onDone}) {
    String? err;
    var busy = false;
    showSheet(context, (ctx) {
      return StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: ts(22)),
            const SizedBox(height: 6),
            Text(hint, textAlign: TextAlign.center, style: ts(14, color: C.sub, w: FontWeight.w700)),
            const SizedBox(height: 14),
            for (final f in fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(controller: f.$3, obscureText: f.$2, enabled: !busy, style: ts(17), decoration: InputDecoration(labelText: f.$1, border: const OutlineInputBorder())),
              ),
            if (err != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(err!, textAlign: TextAlign.center, style: ts(14, color: C.red, w: FontWeight.w700))),
            BigButton(busy ? 'PLEASE WAIT...' : action, color: danger ? C.red : C.green, edge: danger ? C.redD : C.greenD, onTap: busy
                ? null
                : () async {
                    final bad = check?.call();
                    if (bad != null) return set(() => err = bad);
                    set(() { busy = true; err = null; });
                    try {
                      await run();
                      if (ctx.mounted) Navigator.pop(ctx);
                      onDone?.call();
                    } on ApiException catch (e) {
                      if (ctx.mounted) set(() { busy = false; err = e.friendly; });
                    }
                  }),
          ]),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: account,
        builder: (context, _) {
          final u = account.user;
          if (u == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => context.mounted && Navigator.canPop(context) ? Navigator.pop(context) : null);
            return const Scaffold();
          }
          Widget tile(IconData i, String t, VoidCallback f, {Color? color}) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Chunky.outline(width: double.infinity, onTap: f, child: Row(children: [
                  Icon(i, color: color ?? C.blue), const SizedBox(width: 14), Text(t, style: ts(16, color: color ?? C.text)),
                ])),
              );
          return Scaffold(
            appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Account', style: ts(22))),
            body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 30), children: [
              Center(child: Container(width: 90, height: 90, alignment: Alignment.center, decoration: BoxDecoration(color: C.blueL, shape: BoxShape.circle, border: Border.all(color: C.blue, width: 3)),
                  child: Text(u.avatar.isEmpty ? '🐓' : u.avatar, style: const TextStyle(fontSize: 46)))),
              const SizedBox(height: 10),
              Center(child: Text(u.displayName, style: ts(24))),
              Center(child: Text(u.email, style: ts(14, color: C.sub, w: FontWeight.w700))),
              const SizedBox(height: 4),
              Center(child: Text('Signed in with ${u.providers.map((x) => switch (x) { 'google' => 'Google', 'apple' => 'Apple', _ => 'email' }).join(', ')}', style: ts(13, color: C.sub, w: FontWeight.w700))),
              const SizedBox(height: 6),
              Center(child: Text('Your progress syncs automatically while you are signed in.', textAlign: TextAlign.center, style: ts(13, color: C.sub, w: FontWeight.w600))),
              const SizedBox(height: 20),
              if (!u.verified) const _ConfirmEmail(),
              tile(Icons.badge_rounded, 'Change display name', () {
                final c = TextEditingController(text: u.displayName);
                _form(context, 'Display name', 'Shown to others in the leagues.', [('Display name', false, c)], 'SAVE',
                    () => account.updateProfile(displayName: c.text.trim()), check: () => validateName(c.text));
              }),
              tile(Icons.emoji_emotions_rounded, 'Change avatar', () => showSheet(context, (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Pick an avatar', style: ts(22)),
                    const SizedBox(height: 14),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      for (final a in _avatars)
                        GestureDetector(
                          onTap: () async {
                            Navigator.pop(ctx);
                            try {
                              await account.updateProfile(avatar: a);
                            } on ApiException catch (e) {
                              if (context.mounted) toast(context, e.friendly);
                            }
                          },
                          child: Container(width: 52, height: 52, alignment: Alignment.center, decoration: BoxDecoration(color: a == u.avatar ? C.blueL : C.locked, shape: BoxShape.circle), child: Text(a, style: const TextStyle(fontSize: 28))),
                        ),
                    ]),
                  ]))),
              tile(Icons.lock_rounded, u.hasPassword ? 'Change password' : 'Set a password', () {
                final cur = TextEditingController(), nw = TextEditingController();
                final has = u.hasPassword;
                _form(context, has ? 'Change password' : 'Set a password', has ? 'Other devices will be signed out.' : 'Lets you also sign in with your email. Other devices will be signed out.',
                    [if (has) ('Current password', true, cur), ('New password (8 or more characters)', true, nw)], has ? 'CHANGE PASSWORD' : 'SET PASSWORD',
                    () => account.changePassword(has ? cur.text : null, nw.text),
                    check: () => has && cur.text.isEmpty ? 'Enter your current password.' : validatePassword(nw.text),
                    onDone: () => context.mounted ? toast(context, has ? 'Password changed' : 'Password set') : null);
              }),
              tile(Icons.logout_rounded, 'Sign out', () => showSheet(context, (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Sign out?', style: ts(22)),
                    const SizedBox(height: 8),
                    Text('Your progress stays on this device. Leagues need an account.', textAlign: TextAlign.center, style: ts(15, color: C.sub, w: FontWeight.w700)),
                    const SizedBox(height: 16),
                    BigButton('SIGN OUT', color: C.blue, edge: C.blueD, onTap: () async { Navigator.pop(ctx); await account.signOut(); }),
                  ]))),
              tile(Icons.delete_forever_rounded, 'Delete account', () {
                final pw = TextEditingController();
                final has = u.hasPassword;
                _form(context, 'Delete account?', 'This permanently deletes your account, synced progress and league standing from our server. It cannot be undone. Progress on this device is kept.',
                    [(has ? 'Password' : 'Type DELETE to confirm', has, pw)], 'DELETE FOREVER', () => account.deleteAccount(has ? pw.text : null),
                    check: () => has ? (pw.text.isEmpty ? 'Enter your password to confirm.' : null) : (pw.text.trim() == 'DELETE' ? null : 'Type DELETE to confirm.'), danger: true);
              }, color: C.red),
            ]),
          );
        },
      );
}

/// Shown until the user opens the link we emailed them.
class _ConfirmEmail extends StatefulWidget {
  const _ConfirmEmail();
  @override
  State<_ConfirmEmail> createState() => _ConfirmEmailState();
}

class _ConfirmEmailState extends State<_ConfirmEmail> {
  bool busy = false;

  Future<void> _run(Future<void> Function() f) async {
    setState(() => busy = true);
    try {
      await f();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.friendly);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: C.blueL, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.blue, width: 2)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Confirm your email', style: ts(18)),
          const SizedBox(height: 4),
          Text('We sent a link to ${account.user?.email ?? 'your email'}. Open it, then tap I HAVE CONFIRMED. Check your spam folder too.',
              style: ts(14, color: C.sub, w: FontWeight.w700)),
          const SizedBox(height: 12),
          BigButton(busy ? 'PLEASE WAIT...' : 'I HAVE CONFIRMED', onTap: busy
              ? null
              : () => _run(() async {
                    final ok = await account.refreshVerified();
                    if (context.mounted) toast(context, ok ? 'Email confirmed. Thank you!' : 'Not confirmed yet. Open the link in the email first.');
                  })),
          TextButton(
            onPressed: busy
                ? null
                : () => _run(() async {
                      await account.sendVerification();
                      if (context.mounted) toast(context, 'A new link is on its way.');
                    }),
            child: Text('SEND THE LINK AGAIN', style: ts(14, color: C.blue)),
          ),
        ]),
      );
}
