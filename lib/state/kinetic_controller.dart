import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/kinetic_models.dart';
import '../services/local_db.dart';
import '../services/native_bridge.dart';

class KineticController extends ChangeNotifier {
  final NativeBridge _bridge = NativeBridge();
  final LocalDb _db = LocalDb();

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
  PermissionStatus permissions = const PermissionStatus();
  List<AppUsageItem> usageStats = [];

  Map<String, int> dailyOpens = {};
  int impulsesDeflectedTotal = 0;
  int impulsesDeflectedToday = 0;
  int todayFocusMinutes = 0;

  int selectedDurationMinutes = 25;
  String selectedFocusMode = 'BLOCKLIST';
  bool strictCooldownEnabled = false;

  Timer? _ticker;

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

    final loadedRules = await _db.loadRules();
    rules = {for (final r in loadedRules) r.packageName: r};
    todayFocusMinutes = await _db.getTodayFocusMinutes();

    await Future.wait([
      _bridge.syncRules(rules.values.toList()),
      _bridge.syncSurgicalConfig(surgicalConfig),
      _bridge.syncTamperConfig(tamperConfig),
      _bridge.syncEmergencyDock(emergencyDock),
    ]);

    initialized = true;
    notifyListeners();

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
    final results = await Future.wait([
      _bridge.checkPermissions(),
      _bridge.getFocusStatus(),
      _bridge.getNativeMetrics(),
      _bridge.getUsageStats(),
      _db.getTodayFocusMinutes(),
    ]);

    permissions = results[0] as PermissionStatus;
    focusStatus = results[1] as FocusSessionStatus;

    final metrics = results[2] as Map<String, dynamic>;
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

    usageStats = results[3] as List<AppUsageItem>;
    todayFocusMinutes = results[4] as int;
    notifyListeners();
  }

  Future<void> _onTick() async {
    if (focusStatus.active) {
      focusStatus = await _bridge.getFocusStatus();
      notifyListeners();
    }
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

  Future<void> updateAppRule(AppRule updated) async {
    rules[updated.packageName] = updated;
    await _db.upsertRule(updated);
    await _bridge.syncRules(rules.values.toList());
    notifyListeners();
  }

  Future<void> updateSurgicalConfig(SurgicalConfig updated) async {
    surgicalConfig = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('s_yt_shorts', updated.blockYoutubeShorts);
    await prefs.setBool('s_ig_reels', updated.blockInstagramReels);
    await prefs.setBool('s_in_app_browser', updated.blockInAppBrowsers);
    await _bridge.syncSurgicalConfig(updated);
    notifyListeners();
  }

  Future<void> updateTamperConfig(TamperConfig updated) async {
    // Prevent disabling tamper protection while a Focus Session is active
    if (focusStatus.active) return;
    tamperConfig = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('t_force_stop', updated.blockForceStopUninstall);
    await prefs.setBool('t_accessibility', updated.blockAccessibilityToggle);
    await prefs.setBool('t_datetime', updated.blockDateTimeChanges);
    await prefs.setBool('t_split_screen', updated.blockSplitScreen);
    await prefs.setBool('t_settings_lock', updated.blockSettingsDuringLock);
    await _bridge.syncTamperConfig(updated);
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
    focusStatus = await _bridge.startFocusSession(
      durationMinutes: selectedDurationMinutes,
      mode: selectedFocusMode,
      strictCooldown: strictCooldownEnabled,
      allowlistPackages: examAllowlist,
    );
    await _db.logFocusMinutes(selectedDurationMinutes, selectedFocusMode);
    todayFocusMinutes = await _db.getTodayFocusMinutes();
    notifyListeners();
  }

  Future<void> requestCancelFocusSession() async {
    focusStatus = await _bridge.requestCancelFocusSession();
    notifyListeners();
  }

  Future<void> openPermissionSettings(String target) async {
    await _bridge.openPermissionSettings(target);
  }

  Future<void> deactivateDeviceAdmin() async {
    if (focusStatus.active) return;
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
