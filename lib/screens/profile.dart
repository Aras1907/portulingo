import 'dart:math';
import 'package:flutter/material.dart';
import '../data/course.dart';
import '../state/account.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/mascot_slot.dart';
import 'account.dart';
import 'achievements.dart';
import 'auth.dart';
import 'settings.dart';
import 'shop.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Widget _stat(Widget e, String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            e,
            const SizedBox(height: 4),
            Text(v, style: ts(19)),
            Text(l, style: ts(11, color: C.sub)),
          ]),
        ),
      );

  Widget _avatar(double size) => Container(
        width: size, height: size, alignment: Alignment.center, clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Color(app.avatarColor).withValues(alpha: .2), shape: BoxShape.circle, border: Border.all(color: Color(app.avatarColor), width: 3)),
        child: app.useMascotAvatar
            ? MascotSlot(size: size * .95)
            : Text(app.name.trim().isEmpty ? '?' : app.name.trim()[0].toUpperCase(), style: ts(size * .45, color: Color(app.avatarColor))),
      );

  void _edit(BuildContext context) {
    final ctl = TextEditingController(text: app.name);
    const colors = [0xFF1F6FDB, 0xFF2FB36B, 0xFFE5484D, 0xFFE0762B, 0xFF8E4FD6, 0xFF0E9F9A, 0xFFD6478F];
    showSheet(context, (ctx) => StatefulBuilder(
          builder: (ctx, set) => Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: ctl, maxLength: 20, style: ts(18), decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder())),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                for (final c in colors)
                  GestureDetector(
                    onTap: () => set(() => app.avatarColor = c),
                    child: Container(width: 36, height: 36, decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle, border: Border.all(color: app.avatarColor == c ? C.text : Colors.transparent, width: 3))),
                  ),
              ]),
              SwitchListTile(title: Text('Use mascot as avatar', style: ts(15)), value: app.useMascotAvatar, onChanged: (v) => set(() => app.useMascotAvatar = v)),
              const SizedBox(height: 8),
              BigButton('SAVE', onTap: () {
                app.update(() => app.name = ctl.text.trim().isEmpty ? 'Aprendiz' : ctl.text.trim());
                Navigator.pop(ctx);
              }),
            ]),
          ),
        ));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          final now = app.now;
          final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
          const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
          final vals = [for (final d in days) app.daily[dayKey(d)] ?? 0];
          final top = max(vals.reduce(max), app.dailyGoal);
          final unitsDone = units.where((u) => u.lessons.every((l) => app.isDone(l.id))).length;
          final j = DateTime.parse(app.joined);
          const mn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
          final s = app.stats;
          return ListView(padding: const EdgeInsets.all(20), children: [
            Row(children: [
              const Spacer(),
              IconButton(onPressed: () => Navigator.push(context, slideUp(const SettingsScreen())), icon: Icon(Icons.settings_rounded, color: C.sub, size: 28)),
            ]),
            Center(child: GestureDetector(onTap: () => _edit(context), child: _avatar(96))),
            const SizedBox(height: 10),
            Center(child: GestureDetector(
              onTap: () => _edit(context),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Text(app.name, style: ts(24)), const SizedBox(width: 6), Icon(Icons.edit_rounded, size: 18, color: C.sub)]),
            )),
            Center(child: Text('Joined ${mn[j.month - 1]} ${j.year}', style: ts(13, color: C.sub, w: FontWeight.w700))),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: account,
              builder: (_, _) => Chunky.outline(
                width: double.infinity,
                onTap: () => Navigator.push(context, slideUp(account.signedIn ? const AccountScreen() : const AuthScreen())),
                child: Row(children: [
                  account.signedIn ? Text(account.user!.avatar.isEmpty ? '🙂' : account.user!.avatar, style: const TextStyle(fontSize: 24)) : const AppIcon(Ic.cloud, size: 28),
                  const SizedBox(width: 12),
                  Expanded(child: Text(account.signedIn ? (account.user!.verified ? 'Account · ${account.user!.email}' : 'Confirm your email · ${account.user!.email}') : 'Create a free account to save your progress', overflow: TextOverflow.ellipsis, style: ts(15, color: C.blue))),
                  Icon(Icons.chevron_right_rounded, color: C.sub),
                ]),
              ),
            ),
            const SizedBox(height: 18),
            Row(children: [
              _stat(const AppIcon(Ic.flame, size: 28), '${app.streak}', 'Streak'),
              const SizedBox(width: 8),
              _stat(const AppIcon(Ic.bolt, size: 28), '${app.xp}', 'Total XP'),
              const SizedBox(width: 8),
              app.leaguesOn ? _stat(LeagueBadge(app.leagueTier, app.league.color, size: 28), app.league.name, 'League') : _stat(const AppIcon(Ic.brain, size: 28), '${app.strongWords}', 'Strong words'),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              _stat(const AppIcon(Ic.crown, size: 28), '$unitsDone/${units.length}', 'Units done'),
              const SizedBox(width: 8),
              _stat(const AppIcon(Ic.book, size: 28), '${app.completed.length}/${allLessons.length}', 'Lessons'),
              const SizedBox(width: 8),
              _stat(const AppIcon(Ic.books, size: 28), '${app.wordsLearned}', 'Words'),
            ]),
            const SizedBox(height: 22),
            Text('XP this week', style: ts(18)),
            const SizedBox(height: 10),
            SizedBox(
              height: 130,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text(vals[i] > 0 ? '${vals[i]}' : '', style: ts(11, color: C.sub)),
                      const SizedBox(height: 2),
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: vals[i] / top),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => Container(
                          width: 26, height: 4 + 80 * v,
                          decoration: BoxDecoration(color: vals[i] >= app.dailyGoal ? C.yellow : vals[i] > 0 ? C.blue : C.locked, borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(names[days[i].weekday - 1], style: ts(12, color: C.sub)),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(child: Text('Conquistas', style: ts(18))),
              TextButton(onPressed: () => Navigator.push(context, slideUp(const AchievementsScreen())), child: const Text('SEE ALL')),
            ]),
            SizedBox(
              height: 70,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final a in achievements)
                  Container(
                    width: 64, margin: const EdgeInsets.only(right: 10), alignment: Alignment.center,
                    decoration: BoxDecoration(color: C.card, border: Border.all(color: tierFor(a, s[a.metric] ?? 0) > 0 ? C.yellow : C.line, width: 2), borderRadius: BorderRadius.circular(16)),
                    child: Opacity(opacity: tierFor(a, s[a.metric] ?? 0) > 0 ? 1 : .3, child: AppIcon(a.icon, size: 40)),
                  ),
              ]),
            ),
            if (app.monthBadges.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Monthly badges: ${app.monthBadges.join(', ')}', style: ts(13, color: C.sub, w: FontWeight.w700)),
            ],
            const SizedBox(height: 18),
            Chunky(
              color: C.blue, edge: C.blueD, width: double.infinity,
              onTap: () => Navigator.push(context, slideUp(const ShopScreen())),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const IconTile(Ic.bag, size: 30), const SizedBox(width: 10), Text('LOJA · ${app.gems} gems', style: ts(16, color: Colors.white))]),
            ),
          ]);
        },
      );
}
