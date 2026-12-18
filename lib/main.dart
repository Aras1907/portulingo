import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home.dart';
import 'screens/onboarding.dart';
import 'demo.dart';
import 'firebase_options.dart';
import 'sfx.dart';
import 'state/account.dart';
import 'state/story_progress.dart';
import 'state/app_state.dart';
import 'state/notifier.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  if (demoMode) await seedDemo(await SharedPreferences.getInstance());
  app = AppState(await SharedPreferences.getInstance());
  await Sfx.init();
  Sfx.enabled = app.soundEnabled;
  app.addListener(() => Sfx.enabled = app.soundEnabled);
  await storyProgress.load();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {
    // no network config: the app still works fully offline, signed out
  }
  await account.init(await SharedPreferences.getInstance());
  await Notifier.init();
  app.onScheduleNeeded = () =>
      Notifier.schedule(enabled: app.onboarded && app.reminderOn, minutes: app.reminderMinutes, skipToday: app.activeToday);
  app.onScheduleNeeded!();
  runApp(const PortulingoApp());
}

class PortulingoApp extends StatefulWidget {
  const PortulingoApp({super.key});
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
          final dark = app.themeMode == 2 ||
              (app.themeMode == 0 && WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);
          if (_dark != null && _dark != dark) WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildAll());
          _dark = dark;
          return MaterialApp(
            title: 'Portulingo',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(dark),
            themeAnimationDuration: Duration.zero,
            home: const _Gate(),
            builder: (context, child) {
              // Wide screens (web, tablets): keep the phone layout in a centred column.
              final mq = MediaQuery.of(context);
              if (mq.size.width <= 600) return child!;
              return ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Center(
                  child: SizedBox(
                    width: 560,
                    child: MediaQuery(data: mq.copyWith(size: Size(560, mq.size.height)), child: child!),
                  ),
                ),
              );
            },
          );
        },
      );
}

class _Gate extends StatefulWidget {
  const _Gate();
  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  bool fresh = !app.onboarded;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          if (!app.onboarded) {
            fresh = true;
            return const OnboardingFlow();
          }
          return HomeShell(startFirst: fresh);
        },
      );
}
