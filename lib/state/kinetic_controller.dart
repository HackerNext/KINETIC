import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cat_models.dart';
import '../models/kinetic_models.dart';
import '../services/local_db.dart';
import '../services/native_bridge.dart';

class KineticController extends ChangeNotifier {
  final NativeBridge _bridge = NativeBridge();
  final LocalDb _db = LocalDb();
  final Random _rng = Random();

  bool initialized = false;
  bool loadingApps = false;
  bool hasCompletedOnboarding = false;

  List<InstalledAppInfo> installedApps = [];
  Map<String, AppRule> rules = {};
  SurgicalConfig surgicalConfig = const SurgicalConfig();
  TamperConfig tamperConfig = const TamperConfig();
  List<String> emergencyDock = [];
  List<String> examAllowlist = [];

  FocusSessionStatus focusStatus = const FocusSessionStatus();
  VaultLockStatus vaultStatus = const VaultLockStatus();
  int selectedVaultMinutes = 720; // Default 12H
  PermissionStatus permissions = const PermissionStatus();
  List<AppUsageItem> usageStats = [];

  Map<String, int> dailyOpens = {};
  int impulsesDeflectedTotal = 0;
  int impulsesDeflectedToday = 0;
  int todayFocusMinutes = 0;

  int selectedDurationMinutes = 25;
  String selectedFocusMode = 'BLOCKLIST';
  bool strictCooldownEnabled = false;
  int dailyTargetMinutes = 120;

  List<CatProfile> cats = [];
  String? activeCatId;
  int coins = 0;
  List<String> ownedDurables = [];
  int pendingPunishmentMinutes = 0;
  List<String> penaltyBlockedPackagesToday = [];
  String penaltyBlockedDate = '';
  String lastDailyEvalDate = '';
  String? lastCompletionBanner;

  Timer? _ticker;

  String get todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  CatProfile? get activeCat {
    if (cats.isEmpty) return null;
    for (final c in cats) {
      if (c.id == activeCatId) return c;
    }
    return cats.first;
  }

  bool get hasAnyCriticalCat =>
      cats.any((c) => c.weaknessStage == CatWeaknessStage.criticalWeakest);

  List<String> get ownedToys => ownedDurables
      .where((id) => CatStoreCatalog.byId(id)?.category == StoreCategory.toys)
      .toList();

  List<String> get ownedBeds => ownedDurables
      .where((id) => CatStoreCatalog.byId(id)?.category == StoreCategory.beds)
      .toList();

  bool isDurableOwned(String id) => ownedDurables.contains(id);

  int get effectiveNextSessionDuration =>
      selectedDurationMinutes + pendingPunishmentMinutes;

  /// True whenever Vault Lock OR a Focus Session is active (enforces tighten-only ratchet)
  bool get isVaultOrFocusLocked => vaultStatus.active || focusStatus.active;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    hasCompletedOnboarding = prefs.getBool('has_completed_onboarding') ?? false;

    surgicalConfig = SurgicalConfig(
      blockYoutubeShorts: prefs.getBool('s_yt_shorts') ?? false,
      blockInstagramReels: prefs.getBool('s_ig_reels') ?? false,
      blockInAppBrowsers: prefs.getBool('s_in_app_browser') ?? false,
    );
    tamperConfig = TamperConfig(
      blockForceStopUninstall: prefs.getBool('t_force_stop') ?? false,
      blockAccessibilityToggle: prefs.getBool('t_accessibility') ?? false,
      blockDateTimeChanges: prefs.getBool('t_datetime') ?? false,
      blockSplitScreen: prefs.getBool('t_split_screen') ?? false,
      blockSettingsDuringLock: prefs.getBool('t_settings_lock') ?? false,
    );
    emergencyDock = _decodeStringList(prefs.getString('emergency_dock'));
    examAllowlist = _decodeStringList(prefs.getString('exam_allowlist'));
    strictCooldownEnabled = prefs.getBool('strict_cooldown') ?? false;

    dailyTargetMinutes = prefs.getInt('daily_target_minutes') ?? 120;
    coins = prefs.getInt('cat_coins') ?? 0;
    ownedDurables = _decodeStringList(prefs.getString('cat_owned_durables'));
    activeCatId = prefs.getString('active_cat_id');
    pendingPunishmentMinutes = prefs.getInt('pending_punishment_minutes') ?? 0;
    penaltyBlockedDate = prefs.getString('penalty_blocked_date') ?? '';
    penaltyBlockedPackagesToday = penaltyBlockedDate == todayKey
        ? _decodeStringList(prefs.getString('penalty_blocked_packages'))
        : [];
    lastDailyEvalDate = prefs.getString('last_daily_eval_date') ?? '';

    final loadedRules = await _db.loadRules();
    rules = {for (final r in loadedRules) r.packageName: r};
    cats = await _db.loadCats();
    if (cats.isNotEmpty &&
        (activeCatId == null || !cats.any((c) => c.id == activeCatId))) {
      activeCatId = cats.first.id;
    }
    todayFocusMinutes = await _db.getTodayFocusMinutes();

    await Future.wait([
      _bridge.syncRules(rules.values.toList()),
      _bridge.syncSurgicalConfig(surgicalConfig),
      _bridge.syncTamperConfig(tamperConfig),
      _bridge.syncEmergencyDock(emergencyDock),
      _bridge.syncPenaltyBlocks(penaltyBlockedDate, penaltyBlockedPackagesToday),
    ]);

    initialized = true;
    notifyListeners();

    await _evaluateDailyBiologyAndPenalties();
    await refreshSystemState();
    await loadInstalledApps();

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  Future<void> completeOnboarding() async {
    hasCompletedOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_onboarding', true);
    notifyListeners();
  }

  List<String> _decodeStringList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>).map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> loadInstalledApps() async {
    loadingApps = true;
    notifyListeners();
    installedApps = await _bridge.getInstalledApps();
    loadingApps = false;
    notifyListeners();
  }

  Future<void> refreshSystemState() async {
    await _processCompletedNativeSessions();
    await _evaluateDailyBiologyAndPenalties();

    final results = await Future.wait([
      _bridge.checkPermissions(),
      _bridge.getFocusStatus(),
      _bridge.getVaultStatus(),
      _bridge.getNativeMetrics(),
      _bridge.getUsageStats(),
      _db.getTodayFocusMinutes(),
    ]);

    permissions = results[0] as PermissionStatus;
    focusStatus = results[1] as FocusSessionStatus;
    vaultStatus = results[2] as VaultLockStatus;

    final metrics = results[3] as Map<String, dynamic>;
    impulsesDeflectedTotal =
        (metrics['impulsesDeflectedTotal'] as num?)?.toInt() ?? 0;
    impulsesDeflectedToday =
        (metrics['impulsesDeflectedToday'] as num?)?.toInt() ?? 0;

    final rawOpens = metrics['dailyOpens'];
    if (rawOpens is Map) {
      dailyOpens = rawOpens.map(
        (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
      );
    }

    usageStats = results[4] as List<AppUsageItem>;
    todayFocusMinutes = results[5] as int;
    notifyListeners();
  }

  Future<void> _onTick() async {
    bool changed = false;
    if (focusStatus.active) {
      final updated = await _bridge.getFocusStatus();
      final justEnded = focusStatus.active && !updated.active;
      focusStatus = updated;
      changed = true;
      if (justEnded) {
        await _processCompletedNativeSessions();
        todayFocusMinutes = await _db.getTodayFocusMinutes();
      }
    }
    if (vaultStatus.active) {
      vaultStatus = await _bridge.getVaultStatus();
      changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<void> _processCompletedNativeSessions() async {
    final completed = await _bridge.consumeCompletedSessions();
    if (completed.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    int totalCoinsEarned = 0;

    for (final ev in completed) {
      final mins = (ev['durationMinutes'] as num?)?.toInt() ?? 0;
      final mode = ev['mode'] as String? ?? 'BLOCKLIST';
      final completedFull = ev['completedFull'] as bool? ?? false;
      final punishmentIncluded =
          (ev['punishmentIncluded'] as num?)?.toInt() ?? 0;

      if (mins > 0) {
        await _db.logFocusMinutes(mins, mode);
      }

      if (completedFull && mins > 0) {
        final earned = calculateSessionCoins(mins);
        totalCoinsEarned += earned;
        coins += earned;

        if (punishmentIncluded > 0 && pendingPunishmentMinutes > 0) {
          pendingPunishmentMinutes = 0;
          await prefs.setInt('pending_punishment_minutes', 0);
        }

        bool triggeredRescuePunishment = false;
        for (int i = 0; i < cats.length; i++) {
          final c = cats[i];
          if (c.rescueWarningActive ||
              c.weaknessStage == CatWeaknessStage.criticalWeakest) {
            final updatedCat = c.copyWith(
              rescueWarningActive: false,
              rescueWarningDate: '',
              missedCareDays: 0,
              health: (c.health + 20).clamp(0, 100),
              lastCareDate: todayKey,
            );
            cats[i] = updatedCat;
            await _db.upsertCat(updatedCat);
            triggeredRescuePunishment = true;
          }
        }

        if (triggeredRescuePunishment && punishmentIncluded == 0) {
          pendingPunishmentMinutes = 20 + _rng.nextInt(11); // 20..30 min
          await prefs.setInt(
              'pending_punishment_minutes', pendingPunishmentMinutes);
          lastCompletionBanner =
              'RESCUE COMPLETE! +$earned COINS EARNED. NEXT SESSION HAS +${pendingPunishmentMinutes}M ONE-TIME DISCIPLINE PENALTY.';
        } else {
          lastCompletionBanner =
              'SESSION COMPLETE (${formatHoursMinutes(mins)}) · +$earned COINS EARNED!';
        }
      }
    }

    todayFocusMinutes = await _db.getTodayFocusMinutes();

    if (todayFocusMinutes >= dailyTargetMinutes && cats.isNotEmpty) {
      bool grewAny = false;
      for (int i = 0; i < cats.length; i++) {
        final c = cats[i];
        if (c.lastTargetCountedDate != todayKey) {
          final overdueVaccines = c.dueVaccines.length;
          final wellFed = c.hunger >= 40 && c.hydration >= 40;
          final healthDelta = wellFed ? (overdueVaccines == 0 ? 12 : 4) : -5;
          final updated = c.copyWith(
            ageDays: c.ageDays + 1,
            health: (c.health + healthDelta).clamp(0, 100),
            mood: (c.mood + 15).clamp(0, 100),
            missedCareDays: 0,
            lastCareDate: todayKey,
            lastTargetCountedDate: todayKey,
            rescueWarningActive: false,
            rescueWarningDate: '',
          );
          cats[i] = updated;
          await _db.upsertCat(updated);
          grewAny = true;
        }
      }
      if (grewAny) {
        coins += 40;
        lastCompletionBanner =
            'DAILY TARGET HIT! +40 BONUS COINS & YOUR CAT GREW +1 DAY!';
      }
    }

    await prefs.setInt('cat_coins', coins);
    if (totalCoinsEarned > 0 || completed.isNotEmpty) {
      notifyListeners();
    }
  }

  Future<void> _evaluateDailyBiologyAndPenalties() async {
    if (cats.isEmpty) return;
    final today = todayKey;
    if (lastDailyEvalDate == today) return;

    final prefs = await SharedPreferences.getInstance();

    if (lastDailyEvalDate.isNotEmpty) {
      final prevDate = DateTime.tryParse(lastDailyEvalDate);
      final currDate = DateTime.tryParse(today);
      final daysPassed = (prevDate != null && currDate != null)
          ? currDate.difference(prevDate).inDays.clamp(1, 30)
          : 1;

      bool activateFullDayPenalty = false;

      for (int i = 0; i < cats.length; i++) {
        final c = cats[i];

        if (c.rescueWarningActive &&
            c.rescueWarningDate.isNotEmpty &&
            c.rescueWarningDate != today) {
          activateFullDayPenalty = true;
        }

        final targetDoneYesterday = c.lastTargetCountedDate == lastDailyEvalDate;
        final caredYesterday = c.lastCareDate == lastDailyEvalDate;

        final missedIncrement =
            (targetDoneYesterday || caredYesterday) ? (daysPassed - 1) : daysPassed;
        final newMissed = (c.missedCareDays + missedIncrement).clamp(0, 14);
        final overdueVaccines = c.dueVaccines.length;

        final hungerDrop = (32 * daysPassed).clamp(0, 100);
        final waterDrop = (38 * daysPassed).clamp(0, 100);
        final healthDrop = (newMissed >= c.criticalMissedDayThreshold)
            ? 45
            : (newMissed > 0 ? 22 * newMissed : 0) + (overdueVaccines * 6);

        var updated = c.copyWith(
          hunger: (c.hunger - hungerDrop).clamp(0, 100),
          hydration: (c.hydration - waterDrop).clamp(0, 100),
          mood: (c.mood - (18 * daysPassed)).clamp(0, 100),
          health: (c.health - healthDrop).clamp(10, 100),
          missedCareDays: newMissed,
        );

        if (updated.weaknessStage == CatWeaknessStage.criticalWeakest) {
          updated = updated.copyWith(
            rescueWarningActive: true,
            rescueWarningDate: today,
          );
        }

        cats[i] = updated;
        await _db.upsertCat(updated);
      }

      if (activateFullDayPenalty) {
        final topApps = await _bridge.getPreviousDayTopApps();
        if (topApps.isNotEmpty) {
          penaltyBlockedDate = today;
          penaltyBlockedPackagesToday = topApps;
          await prefs.setString('penalty_blocked_date', today);
          await prefs.setString('penalty_blocked_packages', jsonEncode(topApps));
          await _bridge.syncPenaltyBlocks(today, topApps);
        }
      }
    }

    lastDailyEvalDate = today;
    await prefs.setString('last_daily_eval_date', today);
    notifyListeners();
  }

  void clearCompletionBanner() {
    lastCompletionBanner = null;
    notifyListeners();
  }

  Future<CatProfile> adoptCat({
    required CatBreed breed,
    required String name,
  }) async {
    final created = CatProfile.createRandomized(
      breed: breed,
      name: name,
      todayKey: todayKey,
    );
    cats.add(created);
    activeCatId = created.id;
    await _db.upsertCat(created);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_cat_id', created.id);
    if (lastDailyEvalDate.isEmpty) {
      lastDailyEvalDate = todayKey;
      await prefs.setString('last_daily_eval_date', todayKey);
    }
    notifyListeners();
    return created;
  }

  Future<void> selectCat(String id) async {
    activeCatId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_cat_id', id);
    notifyListeners();
  }

  Future<void> petActiveCat() async {
    final cat = activeCat;
    if (cat == null) return;
    final idx = cats.indexWhere((c) => c.id == cat.id);
    if (idx == -1) return;
    final updated = cat.copyWith(
      mood: (cat.mood + 6).clamp(0, 100),
      lastCareDate: todayKey,
    );
    cats[idx] = updated;
    await _db.upsertCat(updated);
    notifyListeners();
  }

  Future<bool> buyAndFeedItem(CatStoreItem item) async {
    final cat = activeCat;
    if (cat == null || coins < item.price) return false;
    final idx = cats.indexWhere((c) => c.id == cat.id);
    if (idx == -1) return false;

    coins -= item.price;
    final updated = cat.copyWith(
      hunger: (cat.hunger + item.hungerDelta).clamp(0, 100),
      hydration: (cat.hydration + item.hydrationDelta).clamp(0, 100),
      mood: (cat.mood + item.moodDelta).clamp(0, 100),
      health: (cat.health + item.healthDelta).clamp(0, 100),
      missedCareDays: (cat.hunger + item.hungerDelta >= 50 &&
              cat.hydration + item.hydrationDelta >= 50)
          ? 0
          : cat.missedCareDays,
      lastCareDate: todayKey,
    );
    cats[idx] = updated;
    await _db.upsertCat(updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cat_coins', coins);
    notifyListeners();
    return true;
  }

  Future<bool> buyDurableItem(CatStoreItem item) async {
    if (isDurableOwned(item.id) || coins < item.price) return false;
    coins -= item.price;
    ownedDurables.add(item.id);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cat_coins', coins);
    await prefs.setString('cat_owned_durables', jsonEncode(ownedDurables));

    final cat = activeCat;
    if (cat != null) {
      final idx = cats.indexWhere((c) => c.id == cat.id);
      if (idx != -1) {
        var updated = cat.copyWith(
          mood: (cat.mood + item.moodDelta).clamp(0, 100),
          health: (cat.health + item.healthDelta).clamp(0, 100),
          lastCareDate: todayKey,
        );
        if (item.category == StoreCategory.clothes) {
          updated = updated.copyWith(equippedClothingId: item.id);
        }
        cats[idx] = updated;
        await _db.upsertCat(updated);
      }
    }
    notifyListeners();
    return true;
  }

  Future<void> toggleClothingOnActiveCat(String clothingId) async {
    final cat = activeCat;
    if (cat == null) return;
    final idx = cats.indexWhere((c) => c.id == cat.id);
    if (idx == -1) return;

    final updated = cat.equippedClothingId == clothingId
        ? cat.copyWith(clearClothing: true)
        : cat.copyWith(equippedClothingId: clothingId);
    cats[idx] = updated;
    await _db.upsertCat(updated);
    notifyListeners();
  }

  Future<bool> performVetProcedure(VetProcedure proc) async {
    final cat = activeCat;
    if (cat == null || coins < proc.cost) return false;
    if (!proc.isRepeatable && cat.completedVaccines.contains(proc.id)) {
      return false;
    }
    final idx = cats.indexWhere((c) => c.id == cat.id);
    if (idx == -1) return false;

    coins -= proc.cost;
    final vaccines = List<String>.from(cat.completedVaccines);
    if (!proc.isRepeatable && !vaccines.contains(proc.id)) {
      vaccines.add(proc.id);
    }
    final updated = cat.copyWith(
      health: (cat.health + proc.healthRestore).clamp(0, 100),
      hydration: (cat.hydration + proc.hydrationRestore).clamp(0, 100),
      missedCareDays: 0,
      completedVaccines: vaccines,
      lastCareDate: todayKey,
    );
    cats[idx] = updated;
    await _db.upsertCat(updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('cat_coins', coins);
    notifyListeners();
    return true;
  }

  Future<void> setDailyTargetMinutes(int minutes) async {
    dailyTargetMinutes = minutes.clamp(15, 720);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('daily_target_minutes', dailyTargetMinutes);
    notifyListeners();
  }

  AppRule ruleFor(String packageName) {
    return rules[packageName] ?? AppRule(packageName: packageName);
  }

  List<AppRule> get activeLimitedOrSealedRules {
    return rules.values.where((r) => r.mode != AppRuleMode.open).toList();
  }

  String appNameFor(String packageName) {
    for (final app in installedApps) {
      if (app.packageName == packageName) return app.appName;
    }
    final segments = packageName.split('.');
    return segments.isNotEmpty ? segments.last.toUpperCase() : packageName;
  }

  int _modeStrictness(AppRuleMode mode) {
    switch (mode) {
      case AppRuleMode.open:
        return 0;
      case AppRuleMode.limit:
        return 1;
      case AppRuleMode.seal:
        return 2;
    }
  }

  /// Returns false if blocked by Vault Lock / Active Focus one-way ratchet.
  Future<bool> updateAppRule(AppRule updated) async {
    final current = ruleFor(updated.packageName);
    if (isVaultOrFocusLocked) {
      // One-way ratchet: cannot loosen mode (SEAL -> LIMIT/OPEN or LIMIT -> OPEN)
      if (_modeStrictness(updated.mode) < _modeStrictness(current.mode)) {
        return false;
      }
      // If staying in LIMIT mode, cannot raise daily cap, increase session time, or shorten cooldown
      if (current.mode == AppRuleMode.limit && updated.mode == AppRuleMode.limit) {
        if (updated.dailyOpenCap > current.dailyOpenCap ||
            updated.sessionMinutes > current.sessionMinutes ||
            updated.cooldownMinutes < current.cooldownMinutes) {
          return false;
        }
      }
    }
    rules[updated.packageName] = updated;
    await _db.upsertRule(updated);
    await _bridge.syncRules(rules.values.toList());
    notifyListeners();
    return true;
  }

  /// Returns false if trying to disable an active surgical blocker while Vault/Focus locked.
  Future<bool> updateSurgicalConfig(SurgicalConfig updated) async {
    if (isVaultOrFocusLocked) {
      if ((surgicalConfig.blockYoutubeShorts && !updated.blockYoutubeShorts) ||
          (surgicalConfig.blockInstagramReels && !updated.blockInstagramReels) ||
          (surgicalConfig.blockInAppBrowsers && !updated.blockInAppBrowsers)) {
        return false;
      }
    }
    surgicalConfig = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('s_yt_shorts', updated.blockYoutubeShorts);
    await prefs.setBool('s_ig_reels', updated.blockInstagramReels);
    await prefs.setBool('s_in_app_browser', updated.blockInAppBrowsers);
    await _bridge.syncSurgicalConfig(updated);
    notifyListeners();
    return true;
  }

  /// One-way ratchet: can still turn tamper protections ON while locked, never OFF.
  Future<bool> updateTamperConfig(TamperConfig updated) async {
    if (isVaultOrFocusLocked) {
      if ((tamperConfig.blockForceStopUninstall && !updated.blockForceStopUninstall) ||
          (tamperConfig.blockAccessibilityToggle && !updated.blockAccessibilityToggle) ||
          (tamperConfig.blockDateTimeChanges && !updated.blockDateTimeChanges) ||
          (tamperConfig.blockSplitScreen && !updated.blockSplitScreen) ||
          (tamperConfig.blockSettingsDuringLock && !updated.blockSettingsDuringLock)) {
        return false;
      }
    }
    tamperConfig = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('t_force_stop', updated.blockForceStopUninstall);
    await prefs.setBool('t_accessibility', updated.blockAccessibilityToggle);
    await prefs.setBool('t_datetime', updated.blockDateTimeChanges);
    await prefs.setBool('t_split_screen', updated.blockSplitScreen);
    await prefs.setBool('t_settings_lock', updated.blockSettingsDuringLock);
    await _bridge.syncTamperConfig(updated);
    notifyListeners();
    return true;
  }

  void setSelectedVaultMinutes(int minutes) {
    selectedVaultMinutes = minutes;
    notifyListeners();
  }

  Future<void> startVaultLock() async {
    vaultStatus = await _bridge.startVaultLock(selectedVaultMinutes);
    notifyListeners();
  }

  Future<void> requestVaultCooldownUnlock() async {
    vaultStatus = await _bridge.requestVaultCooldownUnlock();
    notifyListeners();
  }

  Future<void> toggleEmergencyDockApp(String packageName) async {
    if (emergencyDock.contains(packageName)) {
      emergencyDock.remove(packageName);
    } else if (emergencyDock.length < 5) {
      emergencyDock.add(packageName);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('emergency_dock', jsonEncode(emergencyDock));
    await _bridge.syncEmergencyDock(emergencyDock);
    notifyListeners();
  }

  Future<void> toggleExamAllowlistApp(String packageName) async {
    if (examAllowlist.contains(packageName)) {
      examAllowlist.remove(packageName);
    } else if (examAllowlist.length < 5) {
      examAllowlist.add(packageName);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('exam_allowlist', jsonEncode(examAllowlist));
    notifyListeners();
  }

  void setSelectedDuration(int minutes) {
    selectedDurationMinutes = minutes;
    notifyListeners();
  }

  void setSelectedFocusMode(String mode) {
    selectedFocusMode = mode;
    notifyListeners();
  }

  Future<void> setStrictCooldown(bool enabled) async {
    strictCooldownEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('strict_cooldown', enabled);
    notifyListeners();
  }

  Future<void> startFocusSession() async {
    final punishmentApplied = pendingPunishmentMinutes;
    final totalMinutes = selectedDurationMinutes + punishmentApplied;
    focusStatus = await _bridge.startFocusSession(
      durationMinutes: totalMinutes,
      mode: selectedFocusMode,
      strictCooldown: strictCooldownEnabled,
      allowlistPackages: examAllowlist,
      punishmentMinutes: punishmentApplied,
    );
    notifyListeners();
  }

  Future<void> requestCancelFocusSession() async {
    focusStatus = await _bridge.requestCancelFocusSession();
    await _processCompletedNativeSessions();
    todayFocusMinutes = await _db.getTodayFocusMinutes();
    notifyListeners();
  }

  Future<void> openPermissionSettings(String target) async {
    await _bridge.openPermissionSettings(target);
  }

  Future<void> deactivateDeviceAdmin() async {
    if (isVaultOrFocusLocked) return;
    await _bridge.deactivateDeviceAdmin();
    await refreshSystemState();
  }

  int get totalScrollMinutesToday {
    int total = 0;
    for (final item in usageStats) {
      total += item.minutes;
    }
    return total;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
