import 'dart:convert';
import 'dart:typed_data';

enum AppRuleMode { open, limit, seal }

extension AppRuleModeX on AppRuleMode {
  String get wire => name.toUpperCase();

  static AppRuleMode fromWire(String value) {
    switch (value.toUpperCase()) {
      case 'LIMIT':
        return AppRuleMode.limit;
      case 'SEAL':
        return AppRuleMode.seal;
      default:
        return AppRuleMode.open;
    }
  }
}

class InstalledAppInfo {
  final String packageName;
  final String appName;
  final Uint8List? iconBytes;

  InstalledAppInfo({
    required this.packageName,
    required this.appName,
    this.iconBytes,
  });

  factory InstalledAppInfo.fromMap(Map<dynamic, dynamic> map) {
    final rawIcon = map['iconBase64'] as String? ?? '';
    Uint8List? bytes;
    if (rawIcon.isNotEmpty) {
      try {
        bytes = base64Decode(rawIcon);
      } catch (_) {}
    }
    return InstalledAppInfo(
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      iconBytes: bytes,
    );
  }
}

class AppRule {
  final String packageName;
  final AppRuleMode mode;
  final int dailyOpenCap;
  final int sessionMinutes;
  final int cooldownMinutes;

  const AppRule({
    required this.packageName,
    this.mode = AppRuleMode.open,
    this.dailyOpenCap = 5,
    this.sessionMinutes = 5,
    this.cooldownMinutes = 20,
  });

  AppRule copyWith({
    AppRuleMode? mode,
    int? dailyOpenCap,
    int? sessionMinutes,
    int? cooldownMinutes,
  }) {
    return AppRule(
      packageName: packageName,
      mode: mode ?? this.mode,
      dailyOpenCap: dailyOpenCap ?? this.dailyOpenCap,
      sessionMinutes: sessionMinutes ?? this.sessionMinutes,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
    );
  }

  Map<String, dynamic> toMap() => {
        'packageName': packageName,
        'mode': mode.wire,
        'dailyOpenCap': dailyOpenCap,
        'sessionMinutes': sessionMinutes,
        'cooldownMinutes': cooldownMinutes,
      };

  factory AppRule.fromMap(Map<String, dynamic> map) {
    return AppRule(
      packageName: map['packageName'] as String,
      mode: AppRuleModeX.fromWire(map['mode'] as String? ?? 'OPEN'),
      dailyOpenCap: (map['dailyOpenCap'] as num?)?.toInt() ?? 5,
      sessionMinutes: (map['sessionMinutes'] as num?)?.toInt() ?? 5,
      cooldownMinutes: (map['cooldownMinutes'] as num?)?.toInt() ?? 20,
    );
  }
}

class SurgicalConfig {
  final bool blockYoutubeShorts;
  final bool blockInstagramReels;
  final bool blockInAppBrowsers;

  const SurgicalConfig({
    this.blockYoutubeShorts = false,
    this.blockInstagramReels = false,
    this.blockInAppBrowsers = false,
  });

  SurgicalConfig copyWith({
    bool? blockYoutubeShorts,
    bool? blockInstagramReels,
    bool? blockInAppBrowsers,
  }) {
    return SurgicalConfig(
      blockYoutubeShorts: blockYoutubeShorts ?? this.blockYoutubeShorts,
      blockInstagramReels: blockInstagramReels ?? this.blockInstagramReels,
      blockInAppBrowsers: blockInAppBrowsers ?? this.blockInAppBrowsers,
    );
  }

  Map<String, dynamic> toMap() => {
        'blockYoutubeShorts': blockYoutubeShorts,
        'blockInstagramReels': blockInstagramReels,
        'blockInAppBrowsers': blockInAppBrowsers,
      };
}

class TamperConfig {
  final bool blockForceStopUninstall;
  final bool blockAccessibilityToggle;
  final bool blockDateTimeChanges;
  final bool blockSplitScreen;
  final bool blockSettingsDuringLock;

  const TamperConfig({
    this.blockForceStopUninstall = false,
    this.blockAccessibilityToggle = false,
    this.blockDateTimeChanges = false,
    this.blockSplitScreen = false,
    this.blockSettingsDuringLock = false,
  });

  TamperConfig copyWith({
    bool? blockForceStopUninstall,
    bool? blockAccessibilityToggle,
    bool? blockDateTimeChanges,
    bool? blockSplitScreen,
    bool? blockSettingsDuringLock,
  }) {
    return TamperConfig(
      blockForceStopUninstall:
          blockForceStopUninstall ?? this.blockForceStopUninstall,
      blockAccessibilityToggle:
          blockAccessibilityToggle ?? this.blockAccessibilityToggle,
      blockDateTimeChanges: blockDateTimeChanges ?? this.blockDateTimeChanges,
      blockSplitScreen: blockSplitScreen ?? this.blockSplitScreen,
      blockSettingsDuringLock:
          blockSettingsDuringLock ?? this.blockSettingsDuringLock,
    );
  }

  Map<String, dynamic> toMap() => {
        'blockForceStopUninstall': blockForceStopUninstall,
        'blockAccessibilityToggle': blockAccessibilityToggle,
        'blockDateTimeChanges': blockDateTimeChanges,
        'blockSplitScreen': blockSplitScreen,
        'blockSettingsDuringLock': blockSettingsDuringLock,
      };
}

class FocusSessionStatus {
  final bool active;
  final String mode;
  final bool strictCooldown;
  final int remainingSeconds;
  final int elapsedSeconds;
  final int durationMinutes;
  final int punishmentMinutesIncluded;
  final List<String> allowlistPackages;
  final bool cooldownActive;
  final int cooldownRemainingSeconds;

  const FocusSessionStatus({
    this.active = false,
    this.mode = 'BLOCKLIST',
    this.strictCooldown = false,
    this.remainingSeconds = 0,
    this.elapsedSeconds = 0,
    this.durationMinutes = 25,
    this.punishmentMinutesIncluded = 0,
    this.allowlistPackages = const [],
    this.cooldownActive = false,
    this.cooldownRemainingSeconds = 0,
  });

  factory FocusSessionStatus.fromMap(Map<dynamic, dynamic> map) {
    return FocusSessionStatus(
      active: map['active'] as bool? ?? false,
      mode: map['mode'] as String? ?? 'BLOCKLIST',
      strictCooldown: map['strictCooldown'] as bool? ?? false,
      remainingSeconds: (map['remainingSeconds'] as num?)?.toInt() ?? 0,
      elapsedSeconds: (map['elapsedSeconds'] as num?)?.toInt() ?? 0,
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 25,
      punishmentMinutesIncluded:
          (map['punishmentMinutesIncluded'] as num?)?.toInt() ?? 0,
      allowlistPackages: (map['allowlistPackages'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      cooldownActive: map['cooldownActive'] as bool? ?? false,
      cooldownRemainingSeconds:
          (map['cooldownRemainingSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class AppUsageItem {
  final String packageName;
  final String appName;
  final int minutes;
  final int seconds;

  const AppUsageItem({
    required this.packageName,
    required this.appName,
    required this.minutes,
    required this.seconds,
  });

  factory AppUsageItem.fromMap(Map<dynamic, dynamic> map) {
    return AppUsageItem(
      packageName: map['packageName'] as String? ?? '',
      appName: map['appName'] as String? ?? '',
      minutes: (map['minutes'] as num?)?.toInt() ?? 0,
      seconds: (map['seconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class PermissionStatus {
  final bool usageStats;
  final bool accessibility;
  final bool batteryUnrestricted;
  final bool deviceAdmin;
  final bool serviceRunning;

  const PermissionStatus({
    this.usageStats = false,
    this.accessibility = false,
    this.batteryUnrestricted = false,
    this.deviceAdmin = false,
    this.serviceRunning = false,
  });

  bool get allHealthy =>
      usageStats && accessibility && batteryUnrestricted && deviceAdmin;

  factory PermissionStatus.fromMap(Map<dynamic, dynamic> map) {
    return PermissionStatus(
      usageStats: map['usageStats'] as bool? ?? false,
      accessibility: map['accessibility'] as bool? ?? false,
      batteryUnrestricted: map['batteryUnrestricted'] as bool? ?? false,
      deviceAdmin: map['deviceAdmin'] as bool? ?? false,
      serviceRunning: map['serviceRunning'] as bool? ?? false,
    );
  }
}


class VaultLockStatus {
  final bool active;
  final int remainingSeconds;
  final int durationMinutes;
  final bool cooldownActive;
  final int cooldownRemainingSeconds;

  const VaultLockStatus({
    this.active = false,
    this.remainingSeconds = 0,
    this.durationMinutes = 720,
    this.cooldownActive = false,
    this.cooldownRemainingSeconds = 0,
  });

  factory VaultLockStatus.fromMap(Map<dynamic, dynamic> map) {
    return VaultLockStatus(
      active: map['active'] as bool? ?? false,
      remainingSeconds: (map['remainingSeconds'] as num?)?.toInt() ?? 0,
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 720,
      cooldownActive: map['cooldownActive'] as bool? ?? false,
      cooldownRemainingSeconds:
          (map['cooldownRemainingSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}
