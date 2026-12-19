import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/course.dart';
import 'achievements.dart';
import 'league.dart';
import 'quests.dart';
import 'shop.dart';

export 'achievements.dart';
export 'league.dart';
export 'quests.dart';
export 'shop.dart';

late AppState app;
const streakMilestones = [3, 7, 14, 30, 50, 100, 365];

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime _day(String k) => DateTime.parse(k);
int _daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

class QuestChange {
  final Quest quest;
  final int before, after;
  const QuestChange(this.quest, this.before, this.after);
  bool get justCompleted => before < quest.target && after >= quest.target;
}

class LessonResult {
  final int xp, baseXp, perfectBonus, comboBonus, accuracy, seconds, streak, gems;
  final bool streakIncreased, boosted, goalReached, monthlyBadge;
  final int? milestone;
  final List<QuestChange> quests;
  const LessonResult({
    required this.xp, this.baseXp = 0, this.perfectBonus = 0, this.comboBonus = 0, required this.accuracy, required this.seconds,
    required this.streak, required this.streakIncreased, this.gems = 0, this.boosted = false,
    this.goalReached = false, this.monthlyBadge = false, this.milestone, this.quests = const [],
  });
}

class AppState extends ChangeNotifier {
  final SharedPreferences _p;
  final DateTime Function() clock;
  Timer? _timer;
  /// Set in main to reschedule local notifications; null in tests.
  VoidCallback? onScheduleNeeded;

  // progress
  int xp = 0, _streak = 0, dailyGoal = 20, gems = 0, freezes = 0;
  String lastActive = '';
  Set<String> completed = {};
  Set<String> known = {}; // vocab pt keys the user marked "Já sei"
  List<String> mistakes = [];
  Map<String, int> daily = {};
  Set<String> frozen = {}; // days saved by a streak freeze
  Map<String, int> lessonLevel = {}; // lesson id -> crown level 1..5
  Set<int> checkpointsDone = {}, legendaryUnits = {}; // unit indexes
  int speakSkipUntil = 0; // epoch ms: speaking exercises skipped until then
  int lostStreak = 0;
  String lostOn = '';
  Map<String, int> cnt = {};
  Map<String, int> achTier = {};
  // profile / onboarding
  bool onboarded = false;
  String name = 'Aprendiz', reason = '', level = '', joined = '';
  int avatarColor = 0xFF1F6FDB;
  bool useMascotAvatar = true;
  // settings
  bool soundEnabled = true, hapticsEnabled = true, speakingEnabled = true, listeningEnabled = true;
  bool reminderOn = true;
  int reminderMinutes = 19 * 60;
  int themeMode = 0; // 0 system, 1 light, 2 dark
  // shop
  int boostUntil = 0;
  Set<String> owned = {};
  Map<String, String> equipped = {}; // slot -> cosmetic id
  // quests
  String qDay = '', qMonth = '';
  Map<String, int> qProg = {};
  Set<String> qClaimed = {};
  bool chestOpened = false;
  int qMonthCount = 0;
  List<String> monthBadges = [];
  // league
  int leagueTier = 0;
  final List<(Achievement, int)> pendingAch = [];

  DateTime get now => clock();

  AppState(this._p, {DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (boostActive) notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Re-read everything from SharedPreferences (after an account restore wrote new values).
  void reload() {
    _load();
    notifyListeners();
  }

  void _load() {
    final p = _p;
    Map<String, int> ints(String k) => Map<String, int>.from(jsonDecode(p.getString(k) ?? '{}'));
    xp = p.getInt('xp') ?? 0;
    _streak = p.getInt('streak') ?? 0;
    lastActive = p.getString('last') ?? '';
    dailyGoal = p.getInt('goal') ?? 20;
    gems = p.getInt('gems') ?? 0;
    freezes = p.getInt('freezes') ?? 0;
    completed = (p.getStringList('done') ?? []).toSet();
    known = (p.getStringList('known') ?? []).toSet();
    mistakes = p.getStringList('mistakes') ?? [];
    daily = ints('daily');
    frozen = (p.getStringList('frozen') ?? []).toSet();
    lessonLevel = ints('lessonLevel');
    checkpointsDone = (p.getStringList('cpDone') ?? []).map(int.parse).toSet();
    legendaryUnits = (p.getStringList('legendary') ?? []).map(int.parse).toSet();
    speakSkipUntil = p.getInt('speakSkipUntil') ?? 0;
    lostStreak = p.getInt('lostStreak') ?? 0;
    lostOn = p.getString('lostOn') ?? '';
    cnt = ints('cnt');
    achTier = ints('achTier');
    onboarded = p.getBool('onboarded') ?? false;
    name = p.getString('name') ?? 'Aprendiz';
    reason = p.getString('reason') ?? '';
    level = p.getString('level') ?? '';
    joined = p.getString('joined') ?? dayKey(now);
    avatarColor = p.getInt('avatarColor') ?? 0xFF1F6FDB;
    useMascotAvatar = p.getBool('mascotAvatar') ?? true;
    soundEnabled = p.getBool('soundEnabled') ?? true;
    hapticsEnabled = p.getBool('hapticsEnabled') ?? true;
    speakingEnabled = p.getBool('speakingEnabled') ?? true;
    listeningEnabled = p.getBool('listeningEnabled') ?? true;
    reminderOn = p.getBool('reminderOn') ?? true;
    reminderMinutes = p.getInt('reminderMinutes') ?? 19 * 60;
    themeMode = p.getInt('themeMode') ?? 0;
    boostUntil = p.getInt('boostUntil') ?? 0;
    owned = (p.getStringList('owned') ?? []).toSet();
    equipped = Map<String, String>.from(jsonDecode(p.getString('equipped') ?? '{}'));
    qDay = p.getString('qDay') ?? '';
    qMonth = p.getString('qMonth') ?? '';
    qProg = ints('qProg');
    qClaimed = (p.getStringList('qClaimed') ?? []).toSet();
    chestOpened = p.getBool('chestOpened') ?? false;
    qMonthCount = p.getInt('qMonthCount') ?? 0;
    monthBadges = p.getStringList('monthBadges') ?? [];
    leagueTier = p.getInt('leagueTier') ?? 0;
    _sync();
  }

  void _save() {
    final p = _p;
    p.setInt('xp', xp);
    p.setInt('streak', _streak);
    p.setString('last', lastActive);
    p.setInt('goal', dailyGoal);
    p.setInt('gems', gems);
    p.setInt('freezes', freezes);
    p.setStringList('done', completed.toList());
    p.setStringList('known', known.toList());
    p.setStringList('mistakes', mistakes);
    p.setString('daily', jsonEncode(daily));
    p.setStringList('frozen', frozen.toList());
    p.setString('lessonLevel', jsonEncode(lessonLevel));
    p.setStringList('cpDone', [for (final u in checkpointsDone) '$u']);
    p.setStringList('legendary', [for (final u in legendaryUnits) '$u']);
    p.setInt('speakSkipUntil', speakSkipUntil);
    p.setInt('lostStreak', lostStreak);
    p.setString('lostOn', lostOn);
    p.setString('cnt', jsonEncode(cnt));
    p.setString('achTier', jsonEncode(achTier));
    p.setBool('onboarded', onboarded);
    p.setString('name', name);
    p.setString('reason', reason);
    p.setString('level', level);
    p.setString('joined', joined);
    p.setInt('avatarColor', avatarColor);
    p.setBool('mascotAvatar', useMascotAvatar);
    p.setBool('soundEnabled', soundEnabled);
    p.setBool('hapticsEnabled', hapticsEnabled);
    p.setBool('speakingEnabled', speakingEnabled);
    p.setBool('listeningEnabled', listeningEnabled);
    p.setBool('reminderOn', reminderOn);
    p.setInt('reminderMinutes', reminderMinutes);
    p.setInt('themeMode', themeMode);
    p.setInt('boostUntil', boostUntil);
    p.setStringList('owned', owned.toList());
    p.setString('equipped', jsonEncode(equipped));
    p.setString('qDay', qDay);
    p.setString('qMonth', qMonth);
    p.setString('qProg', jsonEncode(qProg));
    p.setStringList('qClaimed', qClaimed.toList());
    p.setBool('chestOpened', chestOpened);
    p.setInt('qMonthCount', qMonthCount);
    p.setStringList('monthBadges', monthBadges);
    p.setInt('leagueTier', leagueTier);
  }

  /// Mutates settings/profile fields, then saves and notifies: `app.update(() => app.soundEnabled = false)`.
  void update(VoidCallback fn) {
    fn();
    _save();
    notifyListeners();
    onScheduleNeeded?.call();
  }

  void haptic({bool heavy = false}) {
    if (!hapticsEnabled) return;
    heavy ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
  }

  // ---------- gems / shop ----------
  void addGems(int n) {
    gems += n;
    cnt['gemsTotal'] = (cnt['gemsTotal'] ?? 0) + n;
  }

  /// Returns false (and changes nothing) if the balance is too low.
  bool spendGems(int n) {
    if (n < 0 || gems < n) return false;
    gems -= n;
    return true;
  }

  String? _buy(int price, String? Function() apply) {
    if (gems < price) return 'Not enough gems';
    final err = apply();
    if (err != null) return err;
    spendGems(price);
    cnt['purchases'] = (cnt['purchases'] ?? 0) + 1;
    _checkAch();
    _save();
    notifyListeners();
    return null;
  }

  /// Shop actions return an error message, or null on success.
  String? buyFreeze() => _buy(freezeCost, () {
        if (freezes >= maxFreezes) return 'You already have $maxFreezes freezes';
        freezes++;
        return null;
      });
  String? buyBoost() => _buy(boostCost, () {
        final base = max(boostUntil, now.millisecondsSinceEpoch);
        boostUntil = base + boostDuration.inMilliseconds;
        return null;
      });
  String? buyCosmetic(String id) {
    final c = cosmeticById(id);
    if (c == null || owned.contains(id)) return 'Already owned';
    return _buy(c.price, () {
      owned.add(id);
      equipped[c.slot] = id;
      return null;
    });
  }

  void toggleEquip(String id) {
    final c = cosmeticById(id);
    if (c == null || !owned.contains(id)) return;
    equipped[c.slot] == id ? equipped.remove(c.slot) : equipped[c.slot] = id;
    _save();
    notifyListeners();
  }

  bool owns(String id) => owned.contains(id);
  Map<String, String> get outfit => Map.unmodifiable(equipped);
  String? get equippedHat => equipped['hat'];
  String? get equippedScarf => equipped['scarf'];
  String? get equippedGlasses => equipped['glasses'];

  bool get boostActive => boostUntil > now.millisecondsSinceEpoch;
  Duration get boostLeft => Duration(milliseconds: max(0, boostUntil - now.millisecondsSinceEpoch));

  // ---------- streak ----------
  void _sync() {
    _checkStreak();
    _rollDay();
  }

  /// Consumes freezes for missed days, or records the streak as lost (repairable for a short while).
  void _checkStreak() {
    if (lastActive.isEmpty || _streak == 0) return;
    final last = _day(lastActive);
    final missed = _daysBetween(last, now) - 1;
    if (missed <= 0) return;
    if (freezes >= missed) {
      freezes -= missed;
      cnt['freezesUsed'] = (cnt['freezesUsed'] ?? 0) + missed;
      for (var i = 1; i <= missed; i++) {
        frozen.add(dayKey(DateTime(last.year, last.month, last.day + i)));
      }
      lastActive = dayKey(DateTime(now.year, now.month, now.day - 1));
      _checkAch();
    } else {
      lostStreak = _streak;
      lostOn = lastActive;
      _streak = 0;
    }
    _save();
  }

  int get streak {
    _checkStreak();
    return _streak;
  }

  bool get activeToday => lastActive == dayKey(now);
  bool get streakAtRisk => streak > 0 && !activeToday;

  /// Repair is offered if the streak was lost at most 2 missed days ago.
  bool get canRepair => lostStreak > 0 && lostOn.isNotEmpty && _daysBetween(_day(lostOn), now) <= 3;

  String? repairStreak() {
    if (!canRepair) return 'Too late to repair';
    if (!spendGems(repairCost)) return 'Not enough gems';
    final last = _day(lostOn);
    for (var i = 1; i < _daysBetween(last, now); i++) {
      frozen.add(dayKey(DateTime(last.year, last.month, last.day + i)));
    }
    final today = activeToday;
    _streak = lostStreak + (today ? _streak : 0);
    if (!today) lastActive = dayKey(DateTime(now.year, now.month, now.day - 1));
    lostStreak = 0;
    lostOn = '';
    _save();
    notifyListeners();
    return null;
  }

  int get todayXp => daily[dayKey(now)] ?? 0;
  bool get goalReachedToday => todayXp >= dailyGoal;

  // ---------- course ----------
  bool isDone(String id) => completed.contains(id);
  bool isUnlocked(String id) {
    final i = allLessons.indexWhere((l) => l.id == id);
    return i == 0 || completed.contains(allLessons[i - 1].id);
  }

  String? get currentId {
    for (final l in allLessons) {
      if (!completed.contains(l.id)) return l.id;
    }
    return null;
  }

  int get wordsLearned => [for (final l in allLessons) if (completed.contains(l.id)) l.vocab.length].fold(0, (a, b) => a + b);

  /// Crown level 0..5 of a lesson (completed lessons without a stored level count as 1).
  int levelOf(String id) => lessonLevel[id] ?? (completed.contains(id) ? 1 : 0);

  bool unitDone(int u) => units[u].lessons.every((l) => completed.contains(l.id));
  bool isLegendary(int u) => legendaryUnits.contains(u);
  bool canLegendary(int u) => unitDone(u);

  void markCheckpoint(int u) {
    checkpointsDone.add(u);
    _save();
    notifyListeners();
  }

  void markLegendary(int u) {
    legendaryUnits.add(u);
    checkpointsDone.add(u);
    cnt['legendary'] = legendaryUnits.length;
    _save();
    notifyListeners();
  }

  bool get speakingSkipped => now.millisecondsSinceEpoch < speakSkipUntil;

  /// "Can't speak now": skip all speaking exercises for 15 minutes.
  void skipSpeaking() => update(() => speakSkipUntil = now.add(const Duration(minutes: 15)).millisecondsSinceEpoch);

  bool isKnown(String pt) => known.contains(pt);
  void markKnown(Iterable<String> pts) => update(() => known.addAll(pts));
  void unmarkKnown(Iterable<String> pts) => update(() => known.removeAll(pts));

  /// Placement: marks every lesson of the first [n] units complete.
  void placeAhead(int n) {
    for (final u in units.take(n)) {
      completed.addAll(u.lessons.map((l) => l.id));
    }
    _save();
    notifyListeners();
  }

  void addMistake(String key) {
    mistakes.remove(key);
    mistakes.insert(0, key);
    if (mistakes.length > 60) mistakes.removeLast();
    _save();
  }

  void clearMistake(String key) {
    if (mistakes.remove(key)) _save();
  }

  // ---------- quests ----------
  void _rollDay() {
    final today = dayKey(now);
    if (qDay != today) {
      qDay = today;
      qProg = {};
      qClaimed = {};
      chestOpened = false;
    }
    final m = today.substring(0, 7);
    if (qMonth != m) {
      qMonth = m;
      qMonthCount = 0;
    }
  }

  List<Quest> get quests {
    _rollDay();
    return questsForDate(now);
  }

  int questProgress(Quest q) => min(qProg[q.type.name] ?? 0, q.target);
  bool questDone(Quest q) => (qProg[q.type.name] ?? 0) >= q.target;
  bool questClaimed(Quest q) => qClaimed.contains(q.type.name);
  bool get chestReady => !chestOpened && quests.every(questDone);

  /// Returns changes; [monthly] is set to true when this bump completed the monthly challenge.
  List<QuestChange> _bump(QType t, int amount, {bool asMax = false}) {
    _rollDay();
    final out = <QuestChange>[];
    for (final q in questsForDate(now).where((q) => q.type == t)) {
      final before = qProg[t.name] ?? 0;
      final after = asMax ? max(before, amount) : before + amount;
      qProg[t.name] = after;
      final c = QuestChange(q, before, after);
      if (c.justCompleted) {
        cnt['quests'] = (cnt['quests'] ?? 0) + 1;
        qMonthCount++;
        if (qMonthCount == monthlyTarget) {
          monthBadges.add(qMonth);
          addGems(monthlyGems);
          _monthlyJustDone = true;
        }
      }
      out.add(c);
    }
    return out;
  }

  bool _monthlyJustDone = false;

  int claimQuest(Quest q) {
    if (!questDone(q) || questClaimed(q)) return 0;
    qClaimed.add(q.type.name);
    addGems(q.gems);
    _checkAch();
    _save();
    notifyListeners();
    return q.gems;
  }

  int openChest() {
    if (!chestReady) return 0;
    chestOpened = true;
    final g = chestGems(now);
    addGems(g);
    _checkAch();
    _save();
    notifyListeners();
    return g;
  }

  /// Hook for the stories feature: call when a story is finished.
  void onStoryCompleted({int xp = 0}) {
    _sync();
    cnt['stories'] = (cnt['stories'] ?? 0) + 1;
    if (xp > 0) _addXp(xp);
    _bump(QType.story, 1);
    addGems(5);
    _checkAch();
    _save();
    notifyListeners();
  }

  bool get monthlyBadgeEarned => monthBadges.contains(qMonth);

  // ---------- league ----------
  /// Tier last reported by the server (GET /v1/league); 0 until the user has signed in and opened Leagues.
  LeagueDef get league => leagueDefs[leagueTier.clamp(0, leagueDefs.length - 1)];

  // ---------- achievements ----------
  Map<String, int> get stats => {
        ...cnt,
        'xp': xp,
        'words': wordsLearned,
        'lessons': completed.length,
        'bestStreak': max(cnt['bestStreak'] ?? 0, _streak),
      };

  void _checkAch() {
    var changed = true;
    while (changed) {
      changed = false;
      final s = stats;
      for (final a in achievements) {
        final t = tierFor(a, s[a.metric] ?? 0), old = achTier[a.id] ?? 0;
        if (t > old) {
          achTier[a.id] = t;
          for (var k = old + 1; k <= t; k++) {
            pendingAch.add((a, k));
            addGems(10 * k);
          }
          changed = true;
        }
      }
    }
  }

  List<(Achievement, int)> takeAchievements() {
    final l = List.of(pendingAch);
    pendingAch.clear();
    return l;
  }

  // ---------- finishing lessons ----------
  void _addXp(int n) {
    final t = dayKey(now);
    xp += n;
    daily[t] = (daily[t] ?? 0) + n;
  }

  /// Applies a finished lesson. [lessonId] null means a practice session.
  LessonResult finish(String? lessonId, int correctFirst, int total, int seconds, {int maxCombo = 0, bool mistakesSession = false}) {
    _sync();
    final practice = lessonId == null;
    final acc = total == 0 ? 100 : (correctFirst * 100 / total).round();
    final perfect = acc == 100;
    final base = practice ? 5 : 10, pb = perfect ? 5 : 0, cb = maxCombo >= 10 ? 4 : maxCombo >= 5 ? 2 : 0;
    final boosted = boostActive;
    final gain = (base + pb + cb) * (boosted ? 2 : 1);
    final lessonGems = min(practice ? 3 + (perfect ? 2 : 0) : 5 + (perfect ? 5 : 0) + (cb > 0 ? 2 : 0), 15);

    final today = dayKey(now), before = streak, goalBefore = todayXp >= dailyGoal;
    final increased = lastActive != today;
    if (increased) {
      _streak = before + 1;
      lastActive = today;
    }
    cnt['bestStreak'] = max(cnt['bestStreak'] ?? 0, _streak);
    _addXp(gain);
    final goalNow = !goalBefore && todayXp >= dailyGoal;
    var gemsGot = lessonGems;
    if (goalNow) {
      gemsGot += 5;
      cnt['goals'] = (cnt['goals'] ?? 0) + 1;
    }
    addGems(gemsGot);
    if (practice) {
      cnt['practice'] = (cnt['practice'] ?? 0) + 1;
    } else {
      lessonLevel[lessonId] = min(5, levelOf(lessonId) + 1);
      completed.add(lessonId);
    }
    if (perfect && !practice) cnt['perfect'] = (cnt['perfect'] ?? 0) + 1;
    cnt['bestCombo'] = max(cnt['bestCombo'] ?? 0, maxCombo);
    final h = now.hour;
    if (!practice && h >= 21) cnt['night'] = (cnt['night'] ?? 0) + 1;
    if (!practice && h < 8) cnt['early'] = (cnt['early'] ?? 0) + 1;

    _monthlyJustDone = false;
    final qc = [
      ..._bump(QType.xp, gain),
      if (!practice) ..._bump(QType.lessons, 1),
      if (perfect && !practice) ..._bump(QType.perfect, 1),
      ..._bump(QType.combo, maxCombo, asMax: true),
      if (mistakesSession) ..._bump(QType.mistakes, 1),
    ];
    _checkAch();
    _save();
    notifyListeners();
    onScheduleNeeded?.call();
    final ms = increased && streakMilestones.contains(_streak) ? _streak : null;
    return LessonResult(
      xp: gain, baseXp: base * (boosted ? 2 : 1), perfectBonus: pb * (boosted ? 2 : 1), comboBonus: cb * (boosted ? 2 : 1),
      accuracy: acc, seconds: seconds, streak: _streak, streakIncreased: increased, gems: gemsGot, boosted: boosted,
      goalReached: goalNow, monthlyBadge: _monthlyJustDone, milestone: ms, quests: qc,
    );
  }

  void setGoal(int g) => update(() => dailyGoal = g);

  void completeOnboarding() => update(() => onboarded = true);

  Future<void> reset() async {
    await _p.clear();
    pendingAch.clear();
    _load();
    notifyListeners();
    onScheduleNeeded?.call();
  }
}
