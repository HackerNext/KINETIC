import 'package:flutter/material.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';

class GuardScreen extends StatelessWidget {
  final KineticController controller;

  const GuardScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final perms = controller.permissions;
        final tamper = controller.tamperConfig;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TAMPER GUARD & DOCK', style: BrutalTypography.display(24)),
              const SizedBox(height: 4),
              Text(
                'Hardened native permissions and anti-bypass locks.',
                style: BrutalTypography.body(13, color: BrutalColors.mutedGray),
              ),
              const SizedBox(height: 18),

              Text('CORE ANDROID PERMISSIONS', style: BrutalTypography.mono(11)),
              const SizedBox(height: 10),
              _PermissionCard(
                title: 'USAGE ACCESS',
                subtitle: 'Reads local foreground app time for analytics',
                granted: perms.usageStats,
                onTap: () => controller.openPermissionSettings('usage'),
              ),
              const SizedBox(height: 10),
              _PermissionCard(
                title: 'ACCESSIBILITY SERVICE',
                subtitle: 'Powers real-time interception, Shorts blocking & overlays',
                granted: perms.accessibility && perms.serviceRunning,
                onTap: () => controller.openPermissionSettings('accessibility'),
              ),
              const SizedBox(height: 10),
              _PermissionCard(
                title: 'BATTERY OPTIMIZATION UNRESTRICTED',
                subtitle: 'Prevents Android Doze from killing the shield engine',
                granted: perms.batteryUnrestricted,
                onTap: () => controller.openPermissionSettings('battery'),
              ),

              const SizedBox(height: 22),

              Text('SETTINGS TAMPER PROTECTION', style: BrutalTypography.mono(11)),
              const SizedBox(height: 10),
              BrutalCard(
                borderColor: BrutalColors.dangerRed,
                child: Column(
                  children: [
                    _GuardToggleRow(
                      title: 'BLOCK FORCE-STOP & UNINSTALL IN APP INFO',
                      value: tamper.blockForceStopUninstall,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockForceStopUninstall: v),
                      ),
                    ),
                    const Divider(color: Color(0xFF2A2A2A), height: 22),
                    _GuardToggleRow(
                      title: 'BLOCK ACCESSIBILITY TOGGLE DURING LOCK',
                      value: tamper.blockAccessibilityToggle,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockAccessibilityToggle: v),
                      ),
                    ),
                    const Divider(color: Color(0xFF2A2A2A), height: 22),
                    _GuardToggleRow(
                      title: 'BLOCK DATE & TIME CHANGES',
                      value: tamper.blockDateTimeChanges,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockDateTimeChanges: v),
                      ),
                    ),
                    const Divider(color: Color(0xFF2A2A2A), height: 22),
                    _GuardToggleRow(
                      title: 'BLOCK SPLIT-SCREEN / FLOATING WINDOWS',
                      value: tamper.blockSplitScreen,
                      onChanged: (v) => controller.updateTamperConfig(
                        tamper.copyWith(blockSplitScreen: v),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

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
  final bool value;
  final ValueChanged<bool> onChanged;

  const _GuardToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: BrutalTypography.mono(11)),
        ),
        const SizedBox(width: 12),
        BrutalSwitch(
          value: value,
          activeColor: BrutalColors.dangerRed,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
