import 'package:flutter/services.dart';
import '../models/kinetic_models.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.kinetic.app/bridge');

  Future<List<InstalledAppInfo>> getInstalledApps() async {
    try {
      final list = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      if (list == null) return [];
      return list
          .whereType<Map<dynamic, dynamic>>()
          .map(InstalledAppInfo.fromMap)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> syncRules(List<AppRule> rules) async {
    try {
      await _channel.invokeMethod('syncRules', {
        'rules': rules.map((r) => r.toMap()).toList(),
      });
    } catch (_) {}
  }

  Future<void> syncSurgicalConfig(SurgicalConfig config) async {
    try {
      await _channel.invokeMethod('syncSurgicalConfig', config.toMap());
    } catch (_) {}
  }

  Future<void> syncTamperConfig(TamperConfig config) async {
    try {
      await _channel.invokeMethod('syncTamperConfig', config.toMap());
    } catch (_) {}
  }

  Future<void> syncEmergencyDock(List<String> packages) async {
    try {
      await _channel.invokeMethod('syncEmergencyDock', {
        'packages': packages.take(5).toList(),
      });
    } catch (_) {}
  }

  Future<void> syncPenaltyBlocks(String dateKey, List<String> packages) async {
    try {
      await _channel.invokeMethod('syncPenaltyBlocks', {
        'dateKey': dateKey,
        'packages': packages,
      });
    } catch (_) {}
  }

  Future<List<String>> getPreviousDayTopApps() async {
    try {
      final list =
          await _channel.invokeMethod<List<dynamic>>('getPreviousDayTopApps');
      if (list == null) return [];
      return list.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  Future<FocusSessionStatus> startFocusSession({
    required int durationMinutes,
    required String mode,
    required bool strictCooldown,
    required List<String> allowlistPackages,
    int punishmentMinutes = 0,
  }) async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'startFocusSession',
        {
          'durationMinutes': durationMinutes,
          'mode': mode,
          'strictCooldown': strictCooldown,
          'allowlistPackages': allowlistPackages,
          'punishmentMinutes': punishmentMinutes,
        },
      );
      if (res != null) return FocusSessionStatus.fromMap(res);
    } catch (_) {}
    return const FocusSessionStatus();
  }

  Future<FocusSessionStatus> requestCancelFocusSession() async {
    try {
      final res = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('requestCancelFocusSession');
      if (res != null) return FocusSessionStatus.fromMap(res);
    } catch (_) {}
    return const FocusSessionStatus();
  }

  Future<List<Map<String, dynamic>>> consumeCompletedSessions() async {
    try {
      final list = await _channel
          .invokeMethod<List<dynamic>>('consumeCompletedSessions');
      if (list == null) return [];
      return list
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<FocusSessionStatus> getFocusStatus() async {
    try {
      final res =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getFocusStatus');
      if (res != null) return FocusSessionStatus.fromMap(res);
    } catch (_) {}
    return const FocusSessionStatus();
  }

  Future<List<AppUsageItem>> getUsageStats() async {
    try {
      final list = await _channel.invokeMethod<List<dynamic>>('getUsageStats');
      if (list == null) return [];
      return list
          .whereType<Map<dynamic, dynamic>>()
          .map(AppUsageItem.fromMap)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getNativeMetrics() async {
    try {
      final res =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getNativeMetrics');
      if (res != null) {
        return res.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {}
    return {};
  }

  Future<PermissionStatus> checkPermissions() async {
    try {
      final res = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('checkPermissions');
      if (res != null) return PermissionStatus.fromMap(res);
    } catch (_) {}
    return const PermissionStatus();
  }

  Future<void> openPermissionSettings(String target) async {
    try {
      await _channel.invokeMethod('openPermissionSettings', {'target': target});
    } catch (_) {}
  }

  Future<bool> deactivateDeviceAdmin() async {
    try {
      final ok = await _channel.invokeMethod<bool>('deactivateDeviceAdmin');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<VaultLockStatus> startVaultLock(int durationMinutes) async {
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'startVaultLock',
        {'durationMinutes': durationMinutes},
      );
      if (res != null) return VaultLockStatus.fromMap(res);
    } catch (_) {}
    return const VaultLockStatus();
  }

  Future<VaultLockStatus> requestVaultCooldownUnlock() async {
    try {
      final res = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('requestVaultCooldownUnlock');
      if (res != null) return VaultLockStatus.fromMap(res);
    } catch (_) {}
    return const VaultLockStatus();
  }

  Future<VaultLockStatus> getVaultStatus() async {
    try {
      final res =
          await _channel.invokeMethod<Map<dynamic, dynamic>>('getVaultStatus');
      if (res != null) return VaultLockStatus.fromMap(res);
    } catch (_) {}
    return const VaultLockStatus();
  }
}
