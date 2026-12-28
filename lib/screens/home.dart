import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../characters/characters.dart';
import '../data/course.dart';
import '../logic/generator.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../sfx.dart';
import '../theme.dart';
import '../update_check.dart';
import '../widgets/update_sheet.dart';
import '../widgets/icons.dart';
import '../widgets/mascot_slot.dart';
import '../widgets/chunky.dart';
import '../widgets/common.dart';
import '../state/account.dart';
import '../widgets/wide.dart';
import 'auth.dart';
import 'leagues.dart';
import 'known_words.dart';
import 'lesson.dart';
import 'practice.dart';
import 'profile.dart';
import 'quests.dart';
import 'settings.dart' show openLink, privacyUrl;
import 'shop.dart';
import 'streak.dart';

void startLesson(BuildContext context, Lesson l) {
  Navigator.push(context, slideUp(LessonScreen(exercises: generateLesson(l), lessonId: l.id, title: l.name)));
}

class HomeShell extends StatefulWidget {
  /// True right after onboarding: jump straight into the first lesson.
  final bool startFirst;
  const HomeShell({super.key, this.startFirst = false});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int tab = 0;
  bool _busy = false, _repairAsked = false, _syncing = false;

  @override
  void initState() {
    super.initState();
    app.addListener(_popups);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (account.signedIn && !account.ready) _resync(); // saved session: catch up with the server first
      if (widget.startFirst) {
        final id = app.currentId;
        if (id != null) startLesson(context, allLessons.firstWhere((l) => l.id == id));
      } else {
        _popups();
      }
      if (!kIsWeb) _updateNotice(); // the website is always the newest version
    });
  }

  /// Tells the user about a newer release, at most once a week.
  Future<void> _updateNotice() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!updateNoticeDue(p, DateTime.now())) return;
      // Wait for a quiet moment: not over a lesson or another popup.
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (await checkForUpdates(context, quiet: true)) markUpdateNoticeShown(p, DateTime.now());
    } catch (_) {} // an update notice must never break the app
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    app.removeListener(_popups);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Back from the background: another device may have synced meanwhile. Not in the middle of a lesson.
    if (s == AppLifecycleState.resumed && account.signedIn && ModalRoute.of(context)?.isCurrent == true) _resync();
  }

  Future<void> _resync() async {
    if (_syncing) return;
    _syncing = true;
    try {
      await finishSignIn(context, resync: true);
    } catch (_) {
      // never let a sync problem break the app; uploads stay paused until the next try
    } finally {
      _syncing = false;
    }
  }

  /// League result, streak repair offer and achievement unlocks; only while Home is the visible route.
  Future<void> _popups() async {
    if (_busy || !mounted || ModalRoute.of(context)?.isCurrent != true) return;
    _busy = true;
    try {
      if (mounted && !_repairAsked && app.canRepair && app.streak == 0) {
        _repairAsked = true;
        await showRepairSheet(context);
      }
      while (mounted && app.pendingAch.isNotEmpty) {
        // ignore: use_build_context_synchronously
        await showAchievementUnlocks(context, app.takeAchievements());
      }
    } finally {
      _busy = false;
    }
  }

  static const _tabs = [(Ic.home, 'Learn'), (Ic.dumbbell, 'Practice'), (Ic.target, 'Quests'), (Ic.trophy, 'Leagues'), (Ic.profile, 'Profile')];

  /// Leagues can be switched off in the settings.
  List<int> get _shown => [for (var i = 0; i < _tabs.length; i++) if (i != 3 || app.leaguesOn) i];

  int get _claimable => app.quests.where((q) => app.questDone(q) && !app.questClaimed(q)).length + (app.chestReady ? 1 : 0);

  Widget _tabIcon(int i, double size) {
    final e = AppIcon(_tabs[i].$1, size: size);
    if (i != 2) return e;
    final n = _claimable;
    return Badge(isLabelVisible: n > 0, label: Text('$n'), child: e);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [const LearnPage(), const PracticePage(), const QuestsPage(), const LeaguesPage(), const ProfilePage()];
    final w = MediaQuery.sizeOf(context).width;
    final page = AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]));
    if (w >= railWidth) return _website(page, w);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          if (tab == 0) const TopBar(),
          Expanded(child: page),
        ]),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: C.line, width: 2))),
        child: ListenableBuilder(
          listenable: app,
          builder: (_, _) => NavigationBar(
            height: 68,
            backgroundColor: C.bg,
            indicatorColor: C.blueL,
            selectedIndex: max(0, _shown.indexOf(tab)),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (i) => setState(() => tab = _shown[i]),
            destinations: [for (final i in _shown) NavigationDestination(icon: _tabIcon(i, 28), label: _tabs[i].$2)],
          ),
        ),
      ),
    );
  }

  /// Big screens: sidebar menu, the page in a centred column and (when there is room) a side panel.
  Widget _website(Widget page, double w) {
    final labels = w >= sidebarWidth, panel = w >= panelWidth;
    final side = BorderSide(color: C.line, width: 2);
    return Scaffold(
      body: SafeArea(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            width: labels ? 240 : 88,
            padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
            decoration: BoxDecoration(border: Border(right: side)),
            child: ListenableBuilder(
              listenable: app,
              builder: (_, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
                  child: Row(mainAxisAlignment: labels ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
                    const CharacterView(Cast.galo, size: 44),
                    if (labels) ...[const SizedBox(width: 6), Text('portulingo', style: ts(26, color: C.green))],
                  ]),
                ),
                for (final i in _shown) _navItem(i, labels),
                _navItem(-1, labels),
              ]),
            ),
          ),
          // Page column and side panel stay together in the middle on very wide windows.
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: panel ? 1100 : 640),
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Column(children: [
                          if (tab == 0 && !panel) const TopBar(),
                          Expanded(child: page),
                        ]),
                      ),
                    ),
                  ),
                  if (panel) ...[const SizedBox(width: 48), SizedBox(width: 380, child: _SidePanel(onTab: (i) => setState(() => tab = i)))],
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  /// [i] == -1 is the shop, which opens as its own page.
  Widget _navItem(int i, bool label) {
    final on = i == tab;
    final icon = i < 0 ? const AppIcon(Ic.bag, size: 30) : _tabIcon(i, 30);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tooltip(
        message: label ? '' : (i < 0 ? 'Shop' : _tabs[i].$2),
        child: Material(
          color: on ? C.blueL : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: on ? C.blue.withValues(alpha: .5) : Colors.transparent, width: 2)),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => i < 0 ? Navigator.push(context, slideUp(const ShopScreen())) : setState(() => tab = i),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: label ? 16 : 0, vertical: 10),
              child: Row(mainAxisAlignment: label ? MainAxisAlignment.start : MainAxisAlignment.center, children: [
                icon,
                if (label) ...[
                  const SizedBox(width: 18),
                  Text((i < 0 ? 'Shop' : _tabs[i].$2).toUpperCase(), style: ts(15, color: on ? C.blue : C.sub)),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Right-hand column of the website layout: stats, sign-up prompt, league and daily quests.
class _SidePanel extends StatelessWidget {
  final void Function(int tab) onTab;
  const _SidePanel({required this.onTab});

  Widget _card(String title, String? action, VoidCallback? onAction, List<Widget> body) => Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(title, style: ts(19))),
            if (action != null) TextButton(onPressed: onAction, child: Text(action, style: ts(14, color: C.blue))),
          ]),
          const SizedBox(height: 10),
          ...body,
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([app, account]),
        builder: (_, _) {
          final l = app.league;
          return ListView(padding: const EdgeInsets.fromLTRB(8, 14, 28, 24), children: [
            const TopBar(),
            const SizedBox(height: 18),
            if (!account.signedIn)
              _card('Create a profile to save your progress!', null, null, [
                BigButton('CREATE A PROFILE', onTap: () => Navigator.push(context, slideUp(const AuthScreen()))),
                const SizedBox(height: 10),
                BigButton('SIGN IN', color: C.blue, edge: C.blueD, onTap: () => Navigator.push(context, slideUp(const AuthScreen(signIn: true)))),
              ]),
            if (app.leaguesOn) _card('Liga ${l.name}', 'VIEW LEAGUE', () => onTab(3), [
              Row(children: [
                LeagueBadge(app.leagueTier, l.color, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    account.signedIn
                        ? '${weekXpOf(app.daily, weekStartOf(DateTime.now()))} XP this week. The top $promoteCount move up on Sunday.'
                        : 'Sign in to compete with other learners every week.',
                    style: ts(15, color: C.sub, w: FontWeight.w700),
                  ),
                ),
              ]),
            ]),
            _card('Daily quests', 'VIEW ALL', () => onTab(2), [for (final q in app.quests) QuestCard(q)]),
            Wrap(alignment: WrapAlignment.center, spacing: 6, children: [
              TextButton(onPressed: () => openLink(privacyUrl), child: Text('PRIVACY', style: ts(12, color: C.sub))),
              TextButton(onPressed: () => openLink('https://github.com/Aras1907/portulingo'), child: Text('SOURCE CODE', style: ts(12, color: C.sub))),
            ]),
          ]);
        },
      );
}

Future<void> showRepairSheet(BuildContext context) => showSheet(context, (ctx) => ListenableBuilder(
      listenable: app,
      builder: (_, _) => Column(mainAxisSize: MainAxisSize.min, children: [
        const MascotSlot(mood: MascotMood.happy, size: 90),
        Text('Bem-vindo de volta!', style: ts(24)),
        const SizedBox(height: 6),
        Text('Good to see you again. Your words and progress are all still here, and you can pick your ${app.lostStreak}-day streak back up.', textAlign: TextAlign.center, style: ts(16, color: C.sub, w: FontWeight.w700)),
        const SizedBox(height: 18),
        BigButton('REPAIR FOR $repairCost GEMS', color: C.blue, edge: C.blueD, onTap: app.gems < repairCost ? null : () {
          final e = app.repairStreak();
          e == null ? Navigator.pop(ctx) : toast(ctx, e);
        }),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('START A NEW ONE', style: ts(15, color: C.sub))),
      ]),
    ));

Future<void> showAchievementUnlocks(BuildContext context, List<(Achievement, int)> list) async {
  Sfx.levelUp();
  for (final (a, tier) in list) {
    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const MascotSlot(mood: MascotMood.happy, size: 70),
            Text('Conquista desbloqueada!', style: ts(14, color: C.sub)),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (_, t, _) => Transform.scale(scale: t, child: AppIcon(a.icon, size: 96)),
            ),
            Text(a.name, style: ts(24)),
            Text(tierNames[min(tier - 1, tierNames.length - 1)], style: ts(16, color: C.yellowD)),
            const SizedBox(height: 6),
            Text(a.desc(a.tiers[tier - 1]), textAlign: TextAlign.center, style: ts(15, color: C.sub, w: FontWeight.w700)),
            const SizedBox(height: 8),
            gemChip(10 * tier, size: 20),
            const SizedBox(height: 16),
            BigButton('NICE!', onTap: () => Navigator.pop(ctx)),
          ]),
        ),
      ),
    );
  }
}

class TopBar extends StatelessWidget {
  const TopBar({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const AppIcon(Ic.flag, size: 30),
            _chip(Ic.flame, '${app.streak}', const Color(0xFFE0762B), () => Navigator.push(context, slideUp(const StreakScreen()))),
            _chip(Ic.gem, '${app.gems}', const Color(0xFF1CA3D9), () => Navigator.push(context, slideUp(const ShopScreen()))),
            if (app.boostActive) _chip(Ic.bolt, '${app.boostLeft.inMinutes + 1}m', C.yellowD, () => Navigator.push(context, slideUp(const ShopScreen()))),
          ]),
        ),
      );

  Widget _chip(Ic e, String n, Color c, VoidCallback? tap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: Row(children: [
          AppIcon(e, size: 26),
          const SizedBox(width: 5),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Text(n, key: ValueKey(n), style: ts(19, color: c)),
          ),
        ]),
      );
}

/// "12 words to review" above the path: older words come first, new lessons after. Hidden when nothing is due.
class ReviewBar extends StatelessWidget {
  const ReviewBar({super.key});
  @override
  Widget build(BuildContext context) {
    final n = app.dueCount;
    if (n == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Chunky.outline(
        fill: C.greenL,
        line: C.green,
        edge: C.greenD,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        onTap: () => startReview(context),
        child: Row(children: [
          const AppIcon(Ic.brain, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n == 1 ? '1 word to refresh' : '$n words to refresh', style: ts(16)),
              Text('Best done before new lessons', style: ts(13, color: C.sub, w: FontWeight.w700)),
            ]),
          ),
          Text('REVIEW', style: ts(14, color: C.dark ? C.green : C.greenD)),
        ]),
      ),
    );
  }
}

const _greyInk = Color(0xFF5E6D88); // on the white buttons of a grey card
const _legend = Color(0xFF8E4DDB), _legendD = Color(0xFF6A2FB3);
const _pathCast = [Cast.lurdes, Cast.tiago, Cast.ines, Cast.manuel, Cast.rita, Cast.bolacha, Cast.galo];

enum _Kind { section, banner, node, checkpoint, legendary, gap }

class _Row {
  final _Kind kind;
  final int u, j;
  const _Row(this.kind, this.u, [this.j = 0]);
  double get height => switch (kind) { _Kind.section => 64, _Kind.banner => 140, _Kind.node => 100, _Kind.checkpoint || _Kind.legendary => 120, _Kind.gap => 12 };
}

/// Five-segment ring: one segment per crown level.
class _RingPainter extends CustomPainter {
  final int level;
  final Color on, off;
  const _RingPainter(this.level, this.on, this.off);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(3, 3, size.width - 6, size.height - 6);
    const seg = 2 * pi / 5, gap = .22;
    for (var i = 0; i < 5; i++) {
      canvas.drawArc(
        rect,
        -pi / 2 + i * seg + gap / 2,
        seg - gap,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = i < level ? on : off,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.level != level || o.on != on || o.off != off;
}

class LearnPage extends StatefulWidget {
  const LearnPage({super.key});
  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> with SingleTickerProviderStateMixin {
  late final AnimationController bounce = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..repeat(reverse: true, count: 8); // points the way, then rests
  final currentKey = GlobalKey();
  final scroll = ScrollController();
  String? selected;
  final topUnit = ValueNotifier<int>(0);
  final showSticky = ValueNotifier<bool>(false);

  // Rebuilt only when a finished unit adds a row; scrolling asks for this on every frame.
  List<_Row>? _cached;
  int _cachedFor = -1;
  List<_Row> _rows() {
    if (_cachedFor != app.completed.length) _cached = null;
    _cachedFor = app.completed.length;
    return _cached ??= _buildRows();
  }

  List<_Row> _buildRows() => [
        for (var u = 0; u < units.length; u++) ...[
          if (cefrSections.any((s) => s.$2 == u)) _Row(_Kind.section, u),
          _Row(_Kind.banner, u),
          for (var j = 0; j < units[u].lessons.length; j++) _Row(_Kind.node, u, j),
          _Row(_Kind.checkpoint, u),
          if (app.unitDone(u)) _Row(_Kind.legendary, u),
          _Row(_Kind.gap, u),
        ],
      ];

  @override
  void initState() {
    super.initState();
    scroll.addListener(_track);
  }

  String? _shown; // the lesson the path last scrolled to

  /// Opens the path at the current lesson, and follows it when lessons get completed or skipped.
  void _follow(String? cur) {
    if (cur == _shown) return;
    _shown = cur;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rows = _rows();
      _open(rows.indexWhere((r) => r.kind == _Kind.node && units[r.u].lessons[r.j].id == cur));
    });
  }

  final _listKey = GlobalKey();

  /// The rows now laid out (they are built lazily), with their real positions.
  RenderSliverMultiBoxAdaptor? get _sliver {
    RenderSliverMultiBoxAdaptor? found;
    void visit(RenderObject o) => o is RenderSliverMultiBoxAdaptor ? found = o : o.visitChildren(visit);
    _listKey.currentContext?.findRenderObject()?.visitChildren(visit);
    return found;
  }

  /// Scrolls to row [target]: jumps by estimated heights, corrects from the rows that got built, then fine-tunes.
  void _open(int target, [int tries = 0]) {
    if (!mounted || !scroll.hasClients || target < 0) return;
    if (currentKey.currentContext case final c?) {
      Scrollable.ensureVisible(c, alignment: .5, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
      return;
    }
    final sliver = _sliver, first = sliver?.firstChild;
    if (first == null || tries > 8) return;
    final rows = _rows(), from = sliver!.indexOf(first);
    var y = scroll.offset + sliver.childMainAxisPosition(first);
    for (var i = min(from, target); i < max(from, target); i++) {
      y += target > from ? rows[i].height : -rows[i].height;
    }
    scroll.jumpTo((y - scroll.position.viewportDimension / 2 + 60).clamp(0.0, scroll.position.maxScrollExtent));
    WidgetsBinding.instance.addPostFrameCallback((_) => _open(target, tries + 1));
  }

  bool _tracking = false;

  /// Keeps the sticky header on the unit at the top of the screen, once the scrolled rows are laid out.
  void _track() {
    if (_tracking) return;
    _tracking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tracking = false;
      final sliver = mounted ? _sliver : null, rows = _rows();
      for (var c = sliver?.firstChild; c != null; c = sliver.childAfter(c)) {
        if (sliver!.childMainAxisPosition(c) + c.size.height <= 40) continue;
        final r = rows[sliver.indexOf(c)];
        topUnit.value = r.u;
        // hidden while the unit's own banner is still on screen
        showSticky.value = r.kind != _Kind.banner && r.kind != _Kind.section;
        return;
      }
    });
  }

  @override
  void dispose() {
    topUnit.dispose();
    showSticky.dispose();
    bounce.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) {
          final cur = app.currentId, rows = _rows();
          _follow(cur);
          final path = Stack(children: [
            ListView.builder(
              key: _listKey,
              controller: scroll,
              padding: const EdgeInsets.only(top: 8, bottom: 40),
              itemCount: rows.length,
              itemBuilder: (_, i) {
                final r = rows[i];
                return RepaintBoundary(
                  child: switch (r.kind) {
                    _Kind.banner => _banner(r.u),
                    _Kind.node => _node(units[r.u], units[r.u].lessons[r.j], r.u, r.j, cur),
                    _Kind.checkpoint => _special(r.u, legendary: false),
                    _Kind.legendary => _special(r.u, legendary: true),
                    _Kind.gap => const SizedBox(height: 12),
                    _Kind.section => _section(r.u),
                  },
                );
              },
            ),
            Positioned(top: 0, left: 0, right: 0, child: ValueListenableBuilder<int>(valueListenable: topUnit, builder: (_, u, _) => ValueListenableBuilder<bool>(valueListenable: showSticky, builder: (_, show, _) => show ? _sticky(u) : const SizedBox.shrink()))),
          ]);
          return Column(children: [const ReviewBar(), Expanded(child: path)]);
        },
      );

  static const _levelNames = {'A1': 'Beginner', 'A2': 'Elementary', 'B1': 'Intermediate', 'B2': 'Upper intermediate'};

  /// Divider at the first unit of each CEFR section.
  Widget _section(int u) {
    final l = cefrOf(u);
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(child: Divider(color: C.line, thickness: 2)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('SECTION $l · ${_levelNames[l]!.toUpperCase()}', style: ts(13, color: C.sub)),
          ),
          Expanded(child: Divider(color: C.line, thickness: 2)),
        ]),
      ),
    );
  }

  Widget _sticky(int u) {
    final unit = units[u];
    final leg = app.isLegendary(u), over = _over(u);
    return Container(
      color: C.bg,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Chunky(
        color: over ? C.locked : leg ? _legend : unit.color,
        edge: over ? C.lineD : leg ? _legendD : unit.dark,
        width: double.infinity,
        depth: 4,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('${cefrOf(u)} · UNIT ${u + 1}', style: ts(12, color: over ? C.sub : leg ? C.yellow : Colors.white70)),
              Text(unit.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(18, color: over ? C.sub : Colors.white)),
            ]),
          ),
          Chunky(
            color: over ? C.lineD : leg ? _legendD : unit.dark,
            edge: Colors.black26,
            depth: 3,
            radius: 12,
            padding: const EdgeInsets.all(8),
            onTap: () => _guide(unit, u),
            child: const AppIcon(Ic.story, size: 24),
          ),
        ]),
      ),
    );
  }

  bool _locked(int u) => u > 0 && !app.isUnlocked(units[u].lessons.first.id);

  /// Every word of the unit is known: it turns grey, and only JÁ SEI and the guidebook stay open.
  bool _over(int u) => app.knowsUnit(u);

  Widget _banner(int u) {
    final unit = units[u];
    final leg = app.isLegendary(u), over = _over(u);
    final color = over ? C.locked : leg ? _legend : unit.color, dark = over ? C.lineD : leg ? _legendD : unit.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Chunky(
        color: color,
        edge: dark,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(leg ? 'UNIT ${u + 1}  ·  LEGENDARY' : '${cefrOf(u)} · UNIT ${u + 1}', style: ts(13, color: over ? C.sub : leg ? C.yellow : Colors.white70)),
              Text(unit.title, style: ts(22, color: over ? C.sub : Colors.white)),
              Text(over ? 'You know every word here' : unit.desc, style: ts(14, color: over ? C.sub : Colors.white, w: FontWeight.w600)),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  Chunky(
                    color: Colors.white,
                    edge: Colors.black26,
                    depth: 3,
                    radius: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    onTap: () => _known(u),
                    child: Text('JÁ SEI', style: ts(13, color: over ? _greyInk : unit.color)),
                  ),
                  if (_locked(u)) Chunky(
                    color: Colors.white,
                    edge: Colors.black26,
                    depth: 3,
                    radius: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    onTap: () => _jump(u),
                    child: Text('JUMP HERE?', style: ts(13, color: unit.color)),
                  ),
                ]),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Chunky(
            color: dark,
            edge: Colors.black26,
            depth: 3,
            radius: 14,
            padding: const EdgeInsets.all(10),
            onTap: () => _guide(unit, u),
            child: const AppIcon(Ic.story, size: 28),
          ),
        ]),
      ),
    );
  }

  Future<void> _known(int u) async {
    final all = await Navigator.push<bool>(context, slideUp(KnownWordsScreen(unit: units[u], unitIndex: u)));
    if (all == true && mounted) toast(context, 'You know this whole unit. Done!');
  }

  void _jump(int u) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CharacterView(Cast.galo, mood: Mood.thinking, size: 90),
            Text('Jump to Unit ${u + 1}?', style: ts(24)),
            const SizedBox(height: 8),
            Text('Pass a short test on everything before it and skip ahead. You can make up to $maxMistakes mistakes.',
                textAlign: TextAlign.center, style: ts(16, color: C.sub, w: FontWeight.w700)),
            const SizedBox(height: 20),
            BigButton('START TEST', color: C.blue, edge: C.blueD, onTap: () {
              Navigator.pop(ctx);
              Navigator.push(context, slideUp(LessonScreen(exercises: generateJumpTest(u), lessonId: null, title: 'Jump to Unit ${u + 1}', mode: LessonMode.jump, unitIndex: u)));
            }),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('NOT NOW', style: ts(15, color: C.sub))),
          ]),
        ),
      );

  void _guide(Unit unit, int u) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Unit ${u + 1} guidebook', style: ts(14, color: unit.color)),
            const SizedBox(height: 4),
            Text(unit.title, style: ts(26)),
            const SizedBox(height: 12),
            Text(unit.tips, style: ts(17, w: FontWeight.w600, h: 1.4)),
            const SizedBox(height: 20),
            BigButton('GOT IT', color: unit.color, edge: unit.dark, onTap: () => Navigator.pop(context)),
          ]),
        ),
      );

  /// Character standing beside a path node (alternating sides, one cast member per unit).
  Widget _deco(int u, int j, bool onLeft, Widget node, {double dx = 0}) {
    // two decorations per unit (j 1 and 3): different cast members and moods
    final second = j == 3;
    final mood = _locked(u) ? Mood.sleepy : (second ? Mood.thinking : Mood.idle);
    return SizedBox(
      width: double.infinity,
      child: Stack(alignment: Alignment.center, children: [
        Transform.translate(offset: Offset(dx, 0), child: node),
        Positioned(
          left: onLeft ? 10 : null,
          right: onLeft ? null : 10,
          bottom: 4,
          child: CharacterView(_pathCast[(u * 2 + (second ? 1 : 0)) % _pathCast.length], mood: mood, size: 64),
        ),
      ]),
    );
  }

  Widget _card(Color color, List<Widget> kids, {Color? border}) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 16, 32, 0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18), border: border == null ? null : Border.all(color: border, width: 3)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: kids),
        ),
      );

  /// Unit-end CHECKPOINT (trophy) and LEGENDARY nodes.
  Widget _special(int u, {required bool legendary}) {
    final unit = units[u];
    final done = app.unitDone(u);
    final id = legendary ? 'L$u' : 'C$u';
    final cleared = legendary ? app.isLegendary(u) : app.checkpointsDone.contains(u);
    final gold = app.isLegendary(u) && !legendary || cleared && legendary;
    final color = legendary ? (cleared ? C.yellow : _legend) : (cleared ? (gold ? C.yellow : unit.color) : (done ? unit.color : C.locked));
    final edge = legendary ? (cleared ? C.yellowD : _legendD) : (cleared ? C.yellowD : (done ? unit.dark : C.lineD));
    final open = legendary ? app.canLegendary(u) : done;
    final sel = selected == id;
    final known = _over(u), over = cleared || known; // grey: finished, or nothing to ask
    final node = Chunky(
      circle: true,
      width: 78,
      height: 78,
      depth: 7,
      color: over ? C.locked : color,
      edge: over ? C.lineD : edge,
      padding: EdgeInsets.zero,
      onTap: () => setState(() => selected = sel ? null : id),
      child: over ? Icon(Icons.check_rounded, size: 38, color: C.sub) : Opacity(opacity: done ? 1 : .45, child: IconTile(legendary ? Ic.star : Ic.trophy, size: 50)),
    );
    final mode = legendary ? LessonMode.legendary : LessonMode.checkpoint;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Column(children: [
        Transform.translate(offset: Offset(legendary ? 50 : -50, 0), child: node),
        const SizedBox(height: 4),
        Text(legendary ? 'LEGENDARY' : 'UNIT REVIEW', style: ts(12, color: legendary && !over ? _legend : C.sub)),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: sel
              ? _card(over ? C.locked : legendary ? _legend : (done ? unit.color : C.locked), [
                  Text(legendary ? 'Legendary challenge' : 'Unit review', style: ts(20, color: done && !over ? Colors.white : C.sub)),
                  Text(
                    known
                        ? 'You know every word here. Nothing left to learn.'
                        : cleared
                        ? 'Done! You can play it again whenever you like.'
                        : legendary
                        ? 'Harder questions, no hints, $maxMistakes mistakes at most. Costs nothing.'
                        : done ? '15 exercises from this whole unit.' : 'Finish every lesson in this unit first.',
                    style: ts(14, color: done && !over ? Colors.white70 : C.sub, w: FontWeight.w700),
                  ),
                  if (open && !known) ...[
                    const SizedBox(height: 12),
                    Chunky(
                      color: Colors.white,
                      edge: Colors.black26,
                      width: double.infinity,
                      onTap: () {
                        setState(() => selected = null);
                        Navigator.push(
                          context,
                          slideUp(LessonScreen(
                            exercises: generateUnitReview(u, null, legendary),
                            lessonId: null,
                            title: legendary ? 'Legendary: ${unit.title}' : 'Review: ${unit.title}',
                            mode: mode,
                            unitIndex: u,
                          )),
                        );
                      },
                      child: Text(cleared ? 'PLAY AGAIN' : legendary ? 'GO LEGENDARY' : 'START REVIEW', style: ts(16, color: over ? _greyInk : legendary ? _legend : unit.color)),
                    ),
                  ],
                ], border: legendary && !over ? C.yellow : null)
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }

  Widget _node(Unit unit, Lesson l, int u, int j, String? cur) {
    final done = app.isDone(l.id), isCur = l.id == cur, open = app.isUnlocked(l.id);
    final level = app.levelOf(l.id);
    final known = done && app.knowsLesson(l), over = known || (done && level >= 5); // grey: nothing left to learn or to earn
    final dx = sin(j * pi / 2) * 70;
    final color = over ? C.locked : done ? C.yellow : (open ? unit.color : C.locked);
    final edge = over ? C.lineD : done ? C.yellowD : (open ? unit.dark : C.lineD);
    final icon = done ? (level >= 5 && !known ? Icons.workspace_premium_rounded : Icons.check_rounded) : (open ? Icons.star_rounded : Icons.lock_rounded);
    Widget node = Chunky(
      circle: true,
      width: 78,
      height: 78,
      depth: 7,
      color: color,
      edge: edge,
      padding: EdgeInsets.zero,
      onTap: () => setState(() => selected = selected == l.id ? null : l.id),
      child: Icon(icon, size: 38, color: over ? C.sub : open ? Colors.white : C.lineD),
    );
    if (level > 0 && !known) {
      node = SizedBox(
        width: 96,
        height: 96,
        child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          Positioned(top: 0, left: 0, right: 0, bottom: 0, child: CustomPaint(painter: _RingPainter(level, over ? C.lineD : C.yellow, C.line))),
          Padding(padding: const EdgeInsets.only(bottom: 4), child: node),
          Positioned(
            right: -2,
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: C.card, border: Border.all(color: over ? C.lineD : C.yellowD, width: 2), borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [const AppIcon(Ic.crown, size: 13), const SizedBox(width: 2), Text('$level', style: ts(11, color: over ? C.sub : C.yellowD))]),
            ),
          ),
        ]),
      );
    }
    if (isCur) {
      node = AnimatedBuilder(
        animation: bounce,
        builder: (_, child) => Transform.translate(offset: Offset(0, -8 * Curves.easeInOut.transform(bounce.value)), child: child),
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
          node,
          Positioned(
            top: -40,
            child: Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: C.card, border: Border.all(color: C.line, width: 2), borderRadius: BorderRadius.circular(12)),
                child: Text('START', style: ts(14, color: unit.color)),
              ),
              Transform.rotate(angle: pi / 4, child: Container(width: 10, height: 10, color: C.card)),
            ]),
          ),
        ]),
      );
    }
    final sel = selected == l.id;
    final side = j == 1 || j == 3; // nodes at the far left/right leave room for a character on the other side
    return Padding(
      key: isCur ? currentKey : null,
      padding: EdgeInsets.only(top: isCur ? 56 : 14, bottom: 4),
      child: Column(children: [
        side ? _deco(u, j, j == 1, node, dx: dx) : Transform.translate(offset: Offset(dx, 0), child: node),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: sel
              ? _card(open && !over ? unit.color : C.locked, [
                  Text(l.name, style: ts(20, color: open && !over ? Colors.white : C.sub)),
                  Text(
                      known
                          ? 'You know every word here. Nothing left to learn.'
                          : over
                          ? 'Level 5 of 5. Done! You can still practise it.'
                          : open
                          ? (done ? 'Level $level of 5. Practise again to level up (+10 XP)' : 'Lesson ${j + 1} of ${unit.lessons.length}')
                          : 'Complete the previous lesson to unlock',
                      style: ts(14, color: open && !over ? Colors.white70 : C.sub, w: FontWeight.w700)),
                  if ((open || over) && !known) ...[
                    const SizedBox(height: 12),
                    Chunky(
                      color: Colors.white,
                      edge: Colors.black26,
                      width: double.infinity,
                      onTap: () {
                        setState(() => selected = null);
                        startLesson(context, l);
                      },
                      child: Text(done ? (level >= 5 ? 'PRACTISE AGAIN' : 'LEVEL UP') : 'START +10 XP', style: ts(16, color: over ? _greyInk : unit.color)),
                    ),
                  ],
                ])
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}
