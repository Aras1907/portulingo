import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home.dart';
import 'screens/onboarding.dart';
import 'demo.dart';
import 'logic/audio.dart';
import 'logic/speech_input.dart';
import 'firebase_options.dart';
import 'sfx.dart';
import 'state/account.dart';
import 'state/story_progress.dart';
import 'state/app_state.dart';
import 'widgets/wide.dart';
import 'licences.dart';
import 'state/notifier.dart';
import 'theme.dart';
import 'tts.dart';

Future<void> main() async {
  registerLicences();
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  if (demoMode) await seedDemo(prefs);
  app = AppState(prefs);
  Sfx.enabled = app.soundEnabled;
  void settings() {
    Sfx.enabled = app.soundEnabled;
    Speech.varied = app.variedVoices;
    SpeechInput.filter = NoiseFilter.values[app.noiseFilter];
  }

  settings();
  app.addListener(settings);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]).ignore();
  // Everything slow runs behind the first frame; _Gate shows a plain splash until it is done.
  runApp(PortulingoApp(boot: _boot(prefs)));
}

/// Order matters only for account.init (needs Firebase); the rest is independent and runs in parallel.
Future<void> _boot(SharedPreferences prefs) async {
  await Future.wait([
    storyProgress.load().catchError((_) {}),
    () async {
      try {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      } catch (_) {
        // no network config: the app still works fully offline, signed out
      }
      await account.init(prefs);
    }(),
  ]);
  // not needed for the first screen: sounds and notifications start after it is up
  Sfx.init().catchError((_) {});
  if (app.speakingEnabled) SpeechInput.prefetch();
  app.onScheduleNeeded = () => Notifier.schedule(
    enabled: app.onboarded && app.reminderOn,
    minutes: app.reminderMinutes,
    skipToday: app.activeToday,
  );
  app.onScheduleNeeded!();
}

class PortulingoApp extends StatefulWidget {
  const PortulingoApp({this.boot, super.key});
  final Future<void>? boot;
  @override
  State<PortulingoApp> createState() => _PortulingoAppState();
}

class _PortulingoAppState extends State<PortulingoApp> with WidgetsBindingObserver {
  bool? _dark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) account.flush();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  /// Colours come from static getters in C, so after a theme flip every element is rebuilt once.
  void _rebuildAll() {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    if (mounted) (context as Element).visitChildren(visit);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (_, _) {
      final dark =
          app.themeMode == 2 ||
          (app.themeMode == 0 && WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);
      if (_dark != null && _dark != dark) WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
      _dark = dark;
      return MaterialApp(
        title: 'Portulingo',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(dark),
        themeAnimationDuration: Duration.zero,
        home: _Gate(widget.boot),
      );
    },
  );
}

class _Gate extends StatefulWidget {
  const _Gate(this.boot);
  final Future<void>? boot;
  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  bool fresh = !app.onboarded;
  late bool booted = widget.boot == null; // no boot future (tests): straight to the app

  @override
  void initState() {
    super.initState();
    widget.boot?.whenComplete(() {
      if (mounted) setState(() => booted = true);
    });
  }

  @override
  Widget build(BuildContext context) => !booted
      ? const ColoredBox(color: Color(0xFF1F6FD9), child: SizedBox.expand())
      : ListenableBuilder(
          listenable: app,
          builder: (_, _) {
            if (!app.onboarded) {
              fresh = true;
              return const Narrow(child: OnboardingFlow());
            }
            return HomeShell(startFirst: fresh);
          },
        );
}
