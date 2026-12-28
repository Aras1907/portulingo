import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../update_check.dart';
import '../widgets/update_sheet.dart';
import '../state/app_state.dart';
import '../state/notifier.dart';
import '../theme.dart';
import '../tts.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';

const privacyUrl = 'https://portulingo-pt.web.app/privacy.html';
const deleteAccountUrl = 'https://portulingo-pt.web.app/delete-account.html';

Future<void> openLink(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _sw(String t, String sub, bool v, void Function(bool) f) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t, style: ts(16)),
        subtitle: Text(sub, style: ts(13, color: C.sub, w: FontWeight.w600)),
        value: v,
        onChanged: (b) => app.update(() => f(b)),
      );

  Widget _link(String t, VoidCallback f) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t, style: ts(16)),
        trailing: Icon(Icons.chevron_right_rounded, color: C.sub),
        onTap: f,
      );

  Widget _h(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 4), child: Text(t, style: ts(14, color: C.blue)));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: C.bg, scrolledUnderElevation: 0, title: Text('Settings', style: ts(22))),
        body: ListenableBuilder(
          listenable: app,
          builder: (_, _) {
            final t = TimeOfDay(hour: app.reminderMinutes ~/ 60, minute: app.reminderMinutes % 60);
            return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 30), children: [
              _h('SOUND AND FEEL'),
              _sw('Sound effects', 'Play sounds during lessons', app.soundEnabled, (b) => app.soundEnabled = b),
              _sw('Haptics', 'Vibrate on answers', app.hapticsEnabled, (b) => app.hapticsEnabled = b),
              _h('EXERCISES'),
              _sw('Speaking exercises', 'Use the microphone', app.speakingEnabled, (b) => app.speakingEnabled = b),
              _sw('Listening exercises', 'Audio-based questions', app.listeningEnabled, (b) => app.listeningEnabled = b),
              if (Speech.voices > 1) _sw('Varied voices', 'Hear different speakers, to train your ear', app.variedVoices, (b) => app.variedVoices = b),
              if (app.speakingEnabled) ...[
                const SizedBox(height: 8),
                Text('Background noise filter', style: ts(16)),
                Text(
                  switch (app.noiseFilter) {
                    0 => 'Never filters. Quickest, for quiet rooms',
                    1 => 'Filters when the place around you is loud',
                    _ => 'Filters every hard-to-hear try. Best for cafés and streets, a little slower',
                  },
                  style: ts(13, color: C.sub, w: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [ButtonSegment(value: 0, label: Text('Off')), ButtonSegment(value: 1, label: Text('Auto')), ButtonSegment(value: 2, label: Text('Always'))],
                  selected: {app.noiseFilter},
                  onSelectionChanged: (s) => app.update(() => app.noiseFilter = s.first),
                ),
              ],
              _h('MOTIVATION'),
              _sw('Weekly leagues', 'Compare your XP with other learners. Turn off to study at your own pace', app.leaguesOn, (b) => app.leaguesOn = b),
              _h('APPEARANCE'),
              SegmentedButton<int>(
                segments: const [ButtonSegment(value: 0, label: Text('System')), ButtonSegment(value: 1, label: Text('Light')), ButtonSegment(value: 2, label: Text('Dark'))],
                selected: {app.themeMode},
                onSelectionChanged: (s) => app.update(() => app.themeMode = s.first),
              ),
              _h('DAILY GOAL'),
              Row(children: [
                for (final g in const [(10, 'Casual'), (20, 'Regular'), (30, 'Serious'), (50, 'Intense')])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Chunky.outline(
                        fill: app.dailyGoal == g.$1 ? C.blueL : null,
                        line: app.dailyGoal == g.$1 ? C.blue : C.line,
                        edge: app.dailyGoal == g.$1 ? C.blueD : C.line,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        onTap: () => app.setGoal(g.$1),
                        child: Column(children: [Text('${g.$1}', style: ts(18, color: app.dailyGoal == g.$1 ? C.blue : C.text)), Text(g.$2, style: ts(10, color: C.sub))]),
                      ),
                    ),
                  ),
              ]),
              if (!kIsWeb) ...[
              _h('REMINDERS'),
              _sw('Daily reminder', 'A nudge from the Galo', app.reminderOn, (b) {
                app.reminderOn = b;
                if (b) Notifier.requestPermission();
              }),
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: app.reminderOn,
                title: Text('Reminder time', style: ts(16)),
                trailing: Text(t.format(context), style: ts(16, color: C.blue)),
                onTap: !app.reminderOn ? null : () async {
                  final r = await showTimePicker(context: context, initialTime: t);
                  if (r != null) app.update(() => app.reminderMinutes = r.hour * 60 + r.minute);
                },
              ),
              ],
              _h('ABOUT'),
              if (!kIsWeb) _link('Check for updates (version $appVersion)', () => checkForUpdates(context)),
              _link('Privacy policy', () => openLink(privacyUrl)),
              _link('Delete account on the web', () => openLink(deleteAccountUrl)),
              _link('Open-source licences', () => showLicensePage(context: context, applicationName: 'Portulingo')),
              const SizedBox(height: 24),
              TextButton(onPressed: () => _confirmReset(context), child: Text('RESET PROGRESS', style: ts(15, color: C.red))),
            ]);
          },
        ),
      );

  void _confirmReset(BuildContext context) => showSheet(context, (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Reset everything?', style: ts(24)),
        const SizedBox(height: 8),
        Text('XP, gems, streak, quests and all completed lessons will be erased.', textAlign: TextAlign.center, style: ts(16, color: C.sub, w: FontWeight.w700)),
        const SizedBox(height: 20),
        BigButton('KEEP MY PROGRESS', color: C.blue, edge: C.blueD, onTap: () => Navigator.pop(ctx)),
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            await app.reset();
            if (context.mounted) Navigator.popUntil(context, (r) => r.isFirst);
          },
          child: Text('RESET', style: ts(16, color: C.red)),
        ),
      ]));
}
