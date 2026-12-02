import 'package:flutter/material.dart';
import '../models/cat_models.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';
import 'cat_adoption_dialog.dart';
import 'cat_sanctuary_screen.dart';

class FocusScreen extends StatelessWidget {
  final KineticController controller;

  const FocusScreen({super.key, required this.controller});

  String _formatClock(int totalSeconds) {
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _engageFocus(BuildContext context) async {
    if (controller.cats.isEmpty) {
      final adopted = await showCatAdoptionDialog(
        context,
        controller,
        isFirstFocusSession: true,
      );
      if (adopted == null) return;
    }
    await controller.startFocusSession();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final focus = controller.focusStatus;
        final plannedWithPenalty = controller.effectiveNextSessionDuration;
        final displaySeconds = focus.active
            ? focus.remainingSeconds
            : plannedWithPenalty * 60;
        final targetPct = (controller.todayFocusMinutes /
                controller.dailyTargetMinutes.clamp(1, 1000))
            .clamp(0.0, 1.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'DEEP FOCUS ENGINE',
                      style: BrutalTypography.display(22),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              CatSanctuaryScreen(controller: controller),
                        ),
                      );
                    },
                    child: BrutalBadge(
                      label: 'CAT · ${controller.coins}C',
                      backgroundColor: BrutalColors.accentMint,
                      textColor: BrutalColors.pureBlack,
                      borderColor: BrutalColors.pureBlack,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Monotonic kernel timer · Only real completed focus time counts.',
                style: BrutalTypography.body(12, color: BrutalColors.mutedGray),
              ),

              if (controller.lastCompletionBanner != null) ...[
                const SizedBox(height: 12),
                BrutalCard(
                  backgroundColor: BrutalColors.accentMint,
                  borderColor: BrutalColors.pureBlack,
                  padding: const EdgeInsets.all(12),
                  onTap: controller.clearCompletionBanner,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          controller.lastCompletionBanner!,
                          style: BrutalTypography.mono(
                            10,
                            color: BrutalColors.pureBlack,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.close,
                        size: 16,
                        color: BrutalColors.pureBlack,
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),

              BrutalCard(
                padding: const EdgeInsets.all(14),
                onTap: () => _openDailyTargetSheet(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'DAILY TARGET · ${formatHoursMinutes(controller.todayFocusMinutes)} / ${formatHoursMinutes(controller.dailyTargetMinutes)}',
                          style: BrutalTypography.mono(
                            11,
                            color: BrutalColors.accentYellow,
                          ),
                        ),
                        Text(
                          'EDIT →',
                          style: BrutalTypography.mono(
                            10,
                            color: BrutalColors.mutedGray,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: BrutalColors.bgPitch,
                        border: Border.all(
                          color: BrutalColors.starkWhite,
                          width: 2,
                        ),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: targetPct,
                        child: Container(color: BrutalColors.accentMint),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              BrutalCard(
                backgroundColor: focus.active
                    ? BrutalColors.accentYellow
                    : BrutalColors.surfaceCharcoal,
                borderColor: focus.active
                    ? BrutalColors.pureBlack
                    : BrutalColors.starkWhite,
                borderWidth: 3,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 26,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: BrutalBadge(
                            label: focus.active
                                ? '● LOCKED · ${focus.mode}'
                                : '● STANDBY · +${calculateSessionCoins(plannedWithPenalty)} COINS ON FINISH',
                            backgroundColor: focus.active
                                ? BrutalColors.pureBlack
                                : BrutalColors.bgPitch,
                            textColor: focus.active
                                ? BrutalColors.accentYellow
                                : BrutalColors.accentMint,
                            borderColor: focus.active
                                ? BrutalColors.pureBlack
                                : BrutalColors.accentMint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _formatClock(displaySeconds),
                      style: BrutalTypography.mono(
                        52,
                        color: focus.active
                            ? BrutalColors.pureBlack
                            : BrutalColors.starkWhite,
                        weight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                    if (!focus.active &&
                        controller.pendingPunishmentMinutes > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: BrutalColors.dangerRed,
                          border: Border.all(
                            color: BrutalColors.pureBlack,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          'ONE-TIME RESCUE PENALTY: +${controller.pendingPunishmentMinutes}M ADDED TO THIS SESSION',
                          textAlign: TextAlign.center,
                          style: BrutalTypography.mono(
                            10,
                            color: BrutalColors.starkWhite,
                          ),
                        ),
                      ),
                    ],
                    if (focus.active && focus.cooldownActive) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: BrutalColors.dangerRed,
                          border: Border.all(
                            color: BrutalColors.pureBlack,
                            width: 2.5,
                          ),
                        ),
                        child: Text(
                          'COOLDOWN UNLOCK IN ${_formatClock(focus.cooldownRemainingSeconds)}',
                          style: BrutalTypography.mono(
                            12,
                            color: BrutalColors.starkWhite,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),

              if (!focus.active) ...[
                Text('LOCKDOWN MODE', style: BrutalTypography.mono(11)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: BrutalCard(
                        padding: const EdgeInsets.all(14),
                        backgroundColor:
                            controller.selectedFocusMode == 'BLOCKLIST'
                                ? BrutalColors.accentYellow
                                : BrutalColors.surfaceCharcoal,
                        borderColor: controller.selectedFocusMode == 'BLOCKLIST'
                            ? BrutalColors.pureBlack
                            : BrutalColors.starkWhite,
                        onTap: () =>
                            controller.setSelectedFocusMode('BLOCKLIST'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'BLOCKLIST',
                              style: BrutalTypography.mono(
                                13,
                                color:
                                    controller.selectedFocusMode == 'BLOCKLIST'
                                        ? BrutalColors.pureBlack
                                        : BrutalColors.starkWhite,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Seals all LIMIT & SEAL apps',
                              style: BrutalTypography.body(
                                11,
                                color:
                                    controller.selectedFocusMode == 'BLOCKLIST'
                                        ? BrutalColors.pureBlack
                                        : BrutalColors.mutedGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BrutalCard(
                        padding: const EdgeInsets.all(14),
                        backgroundColor:
                            controller.selectedFocusMode == 'ALLOWLIST'
                                ? BrutalColors.accentYellow
                                : BrutalColors.surfaceCharcoal,
                        borderColor: controller.selectedFocusMode == 'ALLOWLIST'
                            ? BrutalColors.pureBlack
                            : BrutalColors.starkWhite,
                        onTap: () =>
                            controller.setSelectedFocusMode('ALLOWLIST'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'EXAM ALLOWLIST',
                              style: BrutalTypography.mono(
                                13,
                                color:
                                    controller.selectedFocusMode == 'ALLOWLIST'
                                        ? BrutalColors.pureBlack
                                        : BrutalColors.starkWhite,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Blocks all except 4–5 study apps',
                              style: BrutalTypography.body(
                                11,
                                color:
                                    controller.selectedFocusMode == 'ALLOWLIST'
                                        ? BrutalColors.pureBlack
                                        : BrutalColors.mutedGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                Text('SESSION DURATION', style: BrutalTypography.mono(11)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [15, 25, 45, 50, 60, 90, 120].map((m) {
                    final selected = controller.selectedDurationMinutes == m;
                    return GestureDetector(
                      onTap: () => controller.setSelectedDuration(m),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? BrutalColors.accentYellow
                              : BrutalColors.surfaceCharcoal,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: selected
                                ? BrutalColors.pureBlack
                                : BrutalColors.starkWhite,
                            width: 2.5,
                          ),
                        ),
                        child: Text(
                          formatHoursMinutes(m),
                          style: BrutalTypography.mono(
                            12,
                            color: selected
                                ? BrutalColors.pureBlack
                                : BrutalColors.starkWhite,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                if (controller.selectedFocusMode == 'ALLOWLIST') ...[
                  const SizedBox(height: 18),
                  BrutalCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'EXAM ALLOWLIST APPS (${controller.examAllowlist.length}/5)',
                              style: BrutalTypography.mono(
                                11,
                                color: BrutalColors.accentMint,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _openAllowlistPicker(context),
                              child: Text(
                                'PICK APPS →',
                                style: BrutalTypography.mono(
                                  11,
                                  color: BrutalColors.accentYellow,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (controller.examAllowlist.isEmpty)
                          Text(
                            'Select up to 5 essential study/reference apps allowed during Exam Mode.',
                            style: BrutalTypography.body(
                              12,
                              color: BrutalColors.mutedGray,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: controller.examAllowlist.map((pkg) {
                              return BrutalBadge(
                                label: controller.appNameFor(pkg),
                                backgroundColor: BrutalColors.accentMint,
                                textColor: BrutalColors.pureBlack,
                                borderColor: BrutalColors.pureBlack,
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                BrutalCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'STRICT COOLDOWN MODE',
                              style: BrutalTypography.mono(12),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Requires a mandatory 15-minute waiting countdown before an active lock can be cancelled.',
                              style: BrutalTypography.body(
                                12,
                                color: BrutalColors.mutedGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      BrutalSwitch(
                        value: controller.strictCooldownEnabled,
                        activeColor: BrutalColors.accentYellow,
                        onChanged: controller.setStrictCooldown,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                BrutalButton(
                  fullWidth: true,
                  backgroundColor: BrutalColors.accentYellow,
                  onPressed: () => _engageFocus(context),
                  child: Text(
                    controller.pendingPunishmentMinutes > 0
                        ? 'ENGAGE ${formatHoursMinutes(plannedWithPenalty)} (INCL. PENALTY)'
                        : 'ENGAGE ${formatHoursMinutes(plannedWithPenalty)} LOCKDOWN',
                    style: BrutalTypography.mono(
                      13,
                      color: BrutalColors.pureBlack,
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 12),
                BrutalButton(
                  fullWidth: true,
                  backgroundColor: BrutalColors.dangerRed,
                  borderColor: BrutalColors.pureBlack,
                  onPressed: controller.requestCancelFocusSession,
                  child: Text(
                    focus.strictCooldown
                        ? (focus.cooldownActive
                            ? 'COOLDOWN IN PROGRESS (${_formatClock(focus.cooldownRemainingSeconds)})'
                            : 'REQUEST 15M COOLDOWN UNLOCK')
                        : 'END SESSION EARLY (NO COINS)',
                    style: BrutalTypography.mono(
                      12,
                      color: BrutalColors.starkWhite,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _openDailyTargetSheet(BuildContext context) {
    int tempTarget = controller.dailyTargetMinutes;
    showModalBottomSheet(
      context: context,
      backgroundColor: BrutalColors.bgPitch,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                decoration: const BoxDecoration(
                  color: BrutalColors.bgPitch,
                  border: Border(
                    top: BorderSide(color: BrutalColors.accentYellow, width: 3),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SET DAILY FOCUS TARGET',
                        style: BrutalTypography.display(18)),
                    const SizedBox(height: 6),
                    Text(
                      'Completing your daily target grows your cat by +1 day in real life.',
                      style: BrutalTypography.body(
                          12, color: BrutalColors.mutedGray),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        BrutalButton(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          backgroundColor: BrutalColors.surfaceCharcoal,
                          borderColor: BrutalColors.starkWhite,
                          onPressed: () => setSheetState(
                            () => tempTarget = (tempTarget - 15).clamp(15, 720),
                          ),
                          child: Text('-15M', style: BrutalTypography.mono(13)),
                        ),
                        const SizedBox(width: 18),
                        Text(
                          formatHoursMinutes(tempTarget),
                          style: BrutalTypography.mono(
                            26,
                            color: BrutalColors.accentYellow,
                          ),
                        ),
                        const SizedBox(width: 18),
                        BrutalButton(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          backgroundColor: BrutalColors.surfaceCharcoal,
                          borderColor: BrutalColors.starkWhite,
                          onPressed: () => setSheetState(
                            () => tempTarget = (tempTarget + 15).clamp(15, 720),
                          ),
                          child: Text('+15M', style: BrutalTypography.mono(13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    BrutalButton(
                      fullWidth: true,
                      backgroundColor: BrutalColors.accentMint,
                      onPressed: () async {
                        await controller.setDailyTargetMinutes(tempTarget);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: Text(
                        'SAVE DAILY TARGET',
                        style: BrutalTypography.mono(
                          13,
                          color: BrutalColors.pureBlack,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openAllowlistPicker(BuildContext context) {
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
                    'PICK EXAM ALLOWLIST (${controller.examAllowlist.length}/5)',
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
                            controller.examAllowlist.contains(app.packageName);
                        return BrutalCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          backgroundColor: selected
                              ? BrutalColors.accentMint
                              : BrutalColors.surfaceCharcoal,
                          borderColor: selected
                              ? BrutalColors.pureBlack
                              : BrutalColors.starkWhite,
                          onTap: () =>
                              controller.toggleExamAllowlistApp(app.packageName),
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
