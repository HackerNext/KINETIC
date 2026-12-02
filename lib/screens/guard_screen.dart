import 'package:flutter/material.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';

class GuardScreen extends StatelessWidget {
  final KineticController controller;

  const GuardScreen({super.key, required this.controller});

  String _formatVaultRemaining(int totalSeconds) {
    final days = totalSeconds ~/ 86400;
    final hours = (totalSeconds % 86400) ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    final secs = totalSeconds % 60;
    if (days > 0) {
      return '${days}D ${hours.toString().padLeft(2, '0')}H ${mins.toString().padLeft(2, '0')}M';
    }
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final perms = controller.permissions;
        final tamper = controller.tamperConfig;
        final vault = controller.vaultStatus;
        final isLocked = controller.isVaultOrFocusLocked;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TAMPER GUARD & VAULT', style: BrutalTypography.display(24)),
              const SizedBox(height: 4),
              Text(
                'OS-level uninstall lock, timed Vault Lock, and anti-bypass shields.',
                style: BrutalTypography.body(13, color: BrutalColors.mutedGray),
              ),
              const SizedBox(height: 18),

              // 1. STRICT VAULT LOCK CARD (ONE-WAY RATCHET)
              Text('STRICT VAULT LOCK', style: BrutalTypography.mono(11)),
              const SizedBox(height: 10),
              BrutalCard(
                backgroundColor: vault.active
                    ? BrutalColors.accentYellow
                    : BrutalColors.surfaceCharcoal,
                borderColor: vault.active
                    ? BrutalColors.pureBlack
                    : BrutalColors.accentYellow,
                borderWidth: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        BrutalBadge(
                          label: vault.active
                              ? '● VAULT SEALED'
                              : '● ONE-WAY RATCHET',
                          backgroundColor: vault.active
                              ? BrutalColors.pureBlack
                              : BrutalColors.accentYellow,
                          textColor: vault.active
                              ? BrutalColors.accentYellow
                              : BrutalColors.pureBlack,
                          borderColor: BrutalColors.pureBlack,
                        ),
                        const Spacer(),
                        if (vault.active)
                          Text(
                            _formatVaultRemaining(vault.remainingSeconds),
                            style: BrutalTypography.mono(
                              14,
                              color: BrutalColors.pureBlack,
                              weight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      vault.active
                          ? 'Rules, SEAL toggles, Surgical blockers, Device Admin, and Guard switches cannot be turned OFF or loosened. You can still tighten rules.'
                          : 'Freeze all app limits, SEAL toggles, and Guard switches so you cannot impulsively turn them off. Tightening rules still works.',
                      style: BrutalTypography.body(
                        12,
                        color: vault.active
                            ? BrutalColors.pureBlack
                            : BrutalColors.mutedGray,
                        weight:
                            vault.active ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (!vault.active) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: const [
                          MapEntry('6H', 360),
                          MapEntry('12H', 720),
                          MapEntry('24H', 1440),
                          MapEntry('3D', 4320),
                          MapEntry('7D', 10080),
                        ].map((entry) {
                          final selected =
                              controller.selectedVaultMinutes == entry.value;
                          return GestureDetector(
                            onTap: () =>
                                controller.setSelectedVaultMinutes(entry.value),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? BrutalColors.accentYellow
                                    : BrutalColors.bgPitch,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: selected
                                      ? BrutalColors.pureBlack
                                      : BrutalColors.starkWhite,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                entry.key,
                                style: BrutalTypography.mono(
                                  11,
                                  color: selected
                                      ? BrutalColors.pureBlack
                                      : BrutalColors.starkWhite,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      BrutalButton(
                        fullWidth: true,
                        backgroundColor: BrutalColors.accentYellow,
                        onPressed: controller.startVaultLock,
                        child: Text(
                          'ACTIVATE VAULT LOCK',
                          style: BrutalTypography.mono(
                            12,
                            color: BrutalColors.pureBlack,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ] else ...[
                      BrutalButton(
                        fullWidth: true,
                        backgroundColor: BrutalColors.dangerRed,
                        borderColor: BrutalColors.pureBlack,
                        onPressed: vault.cooldownActive
                            ? null
                            : controller.requestVaultCooldownUnlock,
                        child: Text(
                          vault.cooldownActive
                              ? 'EMERGENCY UNLOCK IN ${_formatVaultRemaining(vault.cooldownRemainingSeconds)}'
                              : 'REQUEST 30M EMERGENCY COOLDOWN UNLOCK',
                          style: BrutalTypography.mono(
                            11,
                            color: BrutalColors.starkWhite,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 2. CORE ANDROID PERMISSIONS
              Text('CORE ANDROID PERMISSIONS', style: BrutalTypography.mono(11)),
              const SizedBox(height: 10),
              _PermissionCard(
                title: 'UNINSTALL PROTECTION (DEVICE ADMIN)',
                subtitle: perms.deviceAdmin
                    ? (isLocked
                        ? 'Active & Locked — cannot be deactivated while Vault or Focus is active.'
                        : 'Active — Android blocks uninstallation. Tap to deactivate.')
                    : 'Required so Android OS physically disables the Uninstall button for KINETIC.',
                granted: perms.deviceAdmin,
                onTap: () {
                  if (perms.deviceAdmin) {
                    if (!isLocked) {
                      controller.deactivateDeviceAdmin();
                    }
                  } else {
                    controller.openPermissionSettings('device_admin');
                  }
                },
              ),
              const SizedBox(height: 10),
              _PermissionCard(
                title: 'ACCESSIBILITY SERVICE',
                subtitle:
                    'Powers real-time interception, Shorts blocking & Settings tamper guard',
                granted: perms.accessibility && perms.serviceRunning,
                onTap: () => controller.openPermissionSettings('accessibility'),
              ),
              const SizedBox(height: 10),
              _PermissionCard(
                title: 'USAGE ACCESS',
                subtitle: 'Reads local foreground app time for analytics',
                granted: perms.usageStats,
                onTap: () => controller.openPermissionSettings('usage'),
              ),
              const SizedBox(height: 10),
              _PermissionCard(
                title: 'BATTERY OPTIMIZATION UNRESTRICTED',
                subtitle: 'Prevents Android Doze from killing the shield engine',
                granted: perms.batteryUnrestricted,
                onTap: () => controller.openPermissionSettings('battery'),
              ),

              const SizedBox(height: 22),

              // 3. SETTINGS TAMPER PROTECTION (ONE-WAY RATCHET WHEN LOCKED)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('SETTINGS TAMPER PROTECTION',
                      style: BrutalTypography.mono(11)),
                  if (isLocked)
                    const BrutalBadge(
                      label: 'CANNOT TURN OFF',
                      backgroundColor: BrutalColors.dangerRed,
                      textColor: BrutalColors.pureBlack,
                      borderColor: BrutalColors.pureBlack,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              BrutalCard(
                borderColor: BrutalColors.dangerRed,
                child: Column(
                  children: [
                    _GuardToggleRow(
                      title: 'BLOCK FORCE-STOP & UNINSTALL IN APP INFO',
                      subtitle:
                          'Blocks App Info, Device Admin deactivation & launcher uninstall popups',
                      value: tamper.blockForceStopUninstall,
                      lockedOffBlocked:
                          isLocked && tamper.blockForceStopUninstall,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockForceStopUninstall: v),
                      ),
                    ),
                    const Divider(color: Color(0xFF2A2A2A), height: 22),
                    _GuardToggleRow(
                      title: 'BLOCK ACCESSIBILITY TOGGLE IN SETTINGS',
                      subtitle:
                          'Prevents turning off KINETIC Shield Engine in Android Accessibility',
                      value: tamper.blockAccessibilityToggle,
                      lockedOffBlocked:
                          isLocked && tamper.blockAccessibilityToggle,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockAccessibilityToggle: v),
                      ),
                    ),
                    const Divider(color: Color(0xFF2A2A2A), height: 22),
                    _GuardToggleRow(
                      title: 'BLOCK ENTIRE SETTINGS APP DURING LOCK',
                      subtitle:
                          'Immediately bounces out of Settings while rules or a Focus Session are active (Quick Settings Wi-Fi/Brightness still work)',
                      value: tamper.blockSettingsDuringLock,
                      lockedOffBlocked:
                          isLocked && tamper.blockSettingsDuringLock,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockSettingsDuringLock: v),
                      ),
                    ),
                    const Divider(color: Color(0xFF2A2A2A), height: 22),
                    _GuardToggleRow(
                      title: 'BLOCK DATE & TIME CHANGES',
                      subtitle:
                          'Blocks System Date & Time settings in addition to monotonic kernel timers',
                      value: tamper.blockDateTimeChanges,
                      lockedOffBlocked:
                          isLocked && tamper.blockDateTimeChanges,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockDateTimeChanges: v),
                      ),
                    ),
                    const Divider(color: Color(0xFF2A2A2A), height: 22),
                    _GuardToggleRow(
                      title: 'BLOCK SPLIT-SCREEN / FLOATING WINDOWS',
                      subtitle:
                          'Prevents multi-window bypasses during Focus Sessions',
                      value: tamper.blockSplitScreen,
                      lockedOffBlocked: isLocked && tamper.blockSplitScreen,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockSplitScreen: v),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 4. EMERGENCY UTILITY DOCK
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'EMERGENCY UTILITY DOCK (${controller.emergencyDock.length}/5)',
                    style: BrutalTypography.mono(11),
                  ),
                  GestureDetector(
                    onTap: () => _openDockPicker(context),
                    child: Text(
                      'CONFIGURE →',
                      style: BrutalTypography.mono(
                        11,
                        color: BrutalColors.accentYellow,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              BrutalCard(
                onTap: () => _openDockPicker(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Always accessible from the bottom dock of any hard-lock overlay (Phone, SMS, Calculator, Camera, UPI/Payments).',
                      style: BrutalTypography.body(
                        12,
                        color: BrutalColors.mutedGray,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (controller.emergencyDock.isEmpty)
                      const BrutalBadge(
                        label: '+ TAP TO SELECT UP TO 5 APPS',
                        backgroundColor: BrutalColors.accentYellow,
                        textColor: BrutalColors.pureBlack,
                        borderColor: BrutalColors.pureBlack,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: controller.emergencyDock.map((pkg) {
                          return BrutalBadge(
                            label: controller.appNameFor(pkg),
                            backgroundColor: BrutalColors.starkWhite,
                            textColor: BrutalColors.pureBlack,
                            borderColor: BrutalColors.pureBlack,
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openDockPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: BrutalColors.bgPitch,
      isScrollControlled: true,
      builder: (ctx) {
        return ListenableBuilder(
          listenable: controller,
          builder: (ctx, _) {
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.72,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: BrutalColors.bgPitch,
                border: Border(
                  top: BorderSide(color: BrutalColors.accentYellow, width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EMERGENCY DOCK (${controller.emergencyDock.length}/5)',
                    style: BrutalTypography.display(18),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: controller.installedApps.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final app = controller.installedApps[idx];
                        final selected =
                            controller.emergencyDock.contains(app.packageName);
                        return BrutalCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          backgroundColor: selected
                              ? BrutalColors.accentYellow
                              : BrutalColors.surfaceCharcoal,
                          borderColor: selected
                              ? BrutalColors.pureBlack
                              : BrutalColors.starkWhite,
                          onTap: () =>
                              controller.toggleEmergencyDockApp(app.packageName),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  app.appName,
                                  style: BrutalTypography.body(
                                    14,
                                    color: selected
                                        ? BrutalColors.pureBlack
                                        : BrutalColors.starkWhite,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank,
                                color: selected
                                    ? BrutalColors.pureBlack
                                    : BrutalColors.starkWhite,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  const _PermissionCard({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BrutalCard(
      onTap: onTap,
      borderColor: granted ? BrutalColors.accentMint : BrutalColors.dangerRed,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: BrutalTypography.mono(12)),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: BrutalTypography.body(12, color: BrutalColors.mutedGray),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          BrutalBadge(
            label: granted ? 'ACTIVE' : 'ENABLE',
            backgroundColor:
                granted ? BrutalColors.accentMint : BrutalColors.dangerRed,
            textColor: BrutalColors.pureBlack,
            borderColor: BrutalColors.pureBlack,
          ),
        ],
      ),
    );
  }
}

class _GuardToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final bool lockedOffBlocked;
  final ValueChanged<bool> onChanged;

  const _GuardToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.lockedOffBlocked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: lockedOffBlocked ? 0.65 : 1.0,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: BrutalTypography.mono(11)),
                const SizedBox(height: 3),
                Text(
                  lockedOffBlocked
                      ? '🔒 Locked ON until Vault Lock / Focus ends'
                      : subtitle,
                  style: BrutalTypography.body(
                    11,
                    color: lockedOffBlocked
                        ? BrutalColors.accentYellow
                        : BrutalColors.mutedGray,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          BrutalSwitch(
            value: value,
            activeColor: BrutalColors.dangerRed,
            onChanged: lockedOffBlocked ? (_) {} : onChanged,
          ),
        ],
      ),
    );
  }
}
