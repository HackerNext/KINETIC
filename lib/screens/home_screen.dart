import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/cat_models.dart';
import '../models/kinetic_models.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';
import '../widgets/cat_3d_viewport.dart';
import '../widgets/local_info_dialogs.dart';
import 'cat_adoption_dialog.dart';
import 'cat_sanctuary_screen.dart';

class HomeScreen extends StatelessWidget {
  final KineticController controller;
  final ValueChanged<int> onNavigate;

  const HomeScreen({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  Future<void> _handleLaunchFocus(BuildContext context) async {
    if (controller.focusStatus.active) {
      onNavigate(2);
      return;
    }
    if (controller.cats.isEmpty) {
      final adopted = await showCatAdoptionDialog(
        context,
        controller,
        isFirstFocusSession: true,
      );
      if (adopted == null) return;
    }
    await controller.startFocusSession();
    onNavigate(2);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final focus = controller.focusStatus;
        final activeRules = controller.activeLimitedOrSealedRules;
        final cat = controller.activeCat;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // TOP APP BAR — ● LOCAL pinned cleanly to the far right corner
              Row(
                children: [
                  const _PrimaryGridLogo(),
                  const SizedBox(width: 10),
                  Text(
                    'KINETIC',
                    style: BrutalTypography.display(22),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => showLocalInfoDialog(context, controller),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: BrutalColors.accentMint,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: BrutalColors.pureBlack,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: BrutalColors.starkWhite,
                            offset: Offset(2, 2),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Text(
                        '● LOCAL',
                        style: BrutalTypography.mono(
                          11,
                          color: BrutalColors.pureBlack,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // SUPER-HEADLINE BLOCK
              Text(
                'OWN YOUR',
                style: BrutalTypography.display(40),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: BrutalColors.accentYellow,
                  border: Border.all(color: BrutalColors.pureBlack, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: BrutalColors.starkWhite,
                      offset: Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Text(
                  'ATTENTION.',
                  style: BrutalTypography.display(
                    38,
                    color: BrutalColors.pureBlack,
                  ),
                ),
              ),

              if (controller.penaltyBlockedPackagesToday.isNotEmpty) ...[
                const SizedBox(height: 16),
                BrutalCard(
                  backgroundColor: BrutalColors.dangerRed,
                  borderColor: BrutalColors.pureBlack,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '⚠ CAT CARE PENALTY ACTIVE TODAY: Yesterday\'s ${controller.penaltyBlockedPackagesToday.length} most-used apps are SEALED until midnight because a critical rescue session was missed.',
                    style: BrutalTypography.mono(
                      10,
                      color: BrutalColors.starkWhite,
                    ),
                  ),
                ),
              ],

              if (controller.hasAnyCriticalCat) ...[
                const SizedBox(height: 16),
                BrutalCard(
                  backgroundColor: BrutalColors.dangerRed,
                  borderColor: BrutalColors.pureBlack,
                  padding: const EdgeInsets.all(14),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            CatSanctuaryScreen(controller: controller),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⚠ CRITICAL CAT WARNING · WEAKEST STAGE',
                        style: BrutalTypography.mono(
                          11,
                          color: BrutalColors.starkWhite,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Complete a Focus Session today to feed your cat or yesterday\'s most-used apps will be blocked all day tomorrow.',
                        style: BrutalTypography.body(
                          12,
                          color: BrutalColors.starkWhite,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // HERO LOCKDOWN CARD
              Container(
                decoration: BoxDecoration(
                  color: BrutalColors.accentYellow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: BrutalColors.pureBlack, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: BrutalColors.starkWhite,
                      offset: Offset(4, 4),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: CustomPaint(
                    painter: const HazardStripePainter(),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Transform.rotate(
                                angle: -4 * math.pi / 180,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: BrutalColors.starkWhite,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: BrutalColors.pureBlack,
                                      width: 2.5,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: BrutalColors.pureBlack,
                                        offset: Offset(3, 3),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.bolt_rounded,
                                    color: BrutalColors.pureBlack,
                                    size: 28,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      focus.active
                                          ? 'LOCKDOWN ENGAGED'
                                          : 'START LOCKDOWN',
                                      style: BrutalTypography.display(
                                        22,
                                        color: BrutalColors.pureBlack,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      focus.active
                                          ? 'Active ${focus.mode} session running on monotonic kernel clock.'
                                          : 'Seal distractions or launch an Exam Allowlist session.',
                                      style: BrutalTypography.body(
                                        13,
                                        color: BrutalColors.pureBlack,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          Row(
                            children: [25, 50, 90].map((mins) {
                              final selected =
                                  controller.selectedDurationMinutes == mins;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: mins == 90 ? 0 : 8,
                                  ),
                                  child: GestureDetector(
                                    onTap: () =>
                                        controller.setSelectedDuration(mins),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? BrutalColors.pureBlack
                                            : BrutalColors.starkWhite,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: BrutalColors.pureBlack,
                                          width: 2.5,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '${mins}M',
                                        style: BrutalTypography.mono(
                                          13,
                                          color: selected
                                              ? BrutalColors.accentYellow
                                              : BrutalColors.pureBlack,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),

                          Row(
                            children: ['BLOCKLIST', 'ALLOWLIST'].map((mode) {
                              final selected =
                                  controller.selectedFocusMode == mode;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    right: mode == 'BLOCKLIST' ? 8 : 0,
                                  ),
                                  child: GestureDetector(
                                    onTap: () =>
                                        controller.setSelectedFocusMode(mode),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? BrutalColors.pureBlack
                                            : BrutalColors.accentYellow,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: BrutalColors.pureBlack,
                                          width: 2.5,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        mode,
                                        style: BrutalTypography.mono(
                                          11,
                                          color: selected
                                              ? BrutalColors.starkWhite
                                              : BrutalColors.pureBlack,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),

                          BrutalButton(
                            fullWidth: true,
                            backgroundColor: BrutalColors.pureBlack,
                            borderColor: BrutalColors.pureBlack,
                            shadowColor: BrutalColors.starkWhite,
                            onPressed: () => _handleLaunchFocus(context),
                            child: Text(
                              focus.active
                                  ? 'OPEN ACTIVE TIMER →'
                                  : (controller.pendingPunishmentMinutes > 0
                                      ? 'LOCK NOW (${controller.effectiveNextSessionDuration}M INCL. +${controller.pendingPunishmentMinutes}M PENALTY)'
                                      : 'LOCK NOW (${controller.selectedDurationMinutes}M ${controller.selectedFocusMode})'),
                              style: BrutalTypography.mono(
                                12,
                                color: BrutalColors.accentYellow,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // INTERACTIVE 3D CAT SANCTUARY CARD
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '3D CAT COMPANION',
                    style: BrutalTypography.mono(12),
                  ),
                  Text(
                    '● ${controller.coins}C · ${formatHoursMinutes(controller.todayFocusMinutes)}/${formatHoursMinutes(controller.dailyTargetMinutes)}',
                    style: BrutalTypography.mono(
                      10,
                      color: BrutalColors.accentMint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (cat == null)
                BrutalCard(
                  borderColor: BrutalColors.accentMint,
                  onTap: () => showCatAdoptionDialog(context, controller),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: BrutalColors.accentMint,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: BrutalColors.pureBlack,
                            width: 2.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.pets_rounded,
                          color: BrutalColors.pureBlack,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ADOPT YOUR DAY-1 KITTEN',
                              style: BrutalTypography.mono(12),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Choose a breed on your first Focus Session to raise a real-time 3D cat.',
                              style: BrutalTypography.body(
                                12,
                                color: BrutalColors.mutedGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: BrutalColors.accentMint,
                      ),
                    ],
                  ),
                )
              else
                Column(
                  children: [
                    Cat3DViewport(
                      cat: cat,
                      ownedToys: controller.ownedToys,
                      ownedBeds: controller.ownedBeds,
                      height: 320,
                      compact: true,
                      onPetted: () => controller.petActiveCat(),
                    ),
                    const SizedBox(height: 10),
                    BrutalButton(
                      fullWidth: true,
                      backgroundColor: BrutalColors.surfaceCharcoal,
                      borderColor: BrutalColors.starkWhite,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CatSanctuaryScreen(controller: controller),
                          ),
                        );
                      },
                      child: Text(
                        'OPEN ${cat.name.toUpperCase()}\'S 3D SANCTUARY (FEED · SHOP · VET) →',
                        style: BrutalTypography.mono(
                          11,
                          color: BrutalColors.accentYellow,
                        ),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 24),

              // ACTIVE RULES STRIP
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ACTIVE FRICTION RULES',
                    style: BrutalTypography.mono(
                      12,
                      color: BrutalColors.starkWhite,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => onNavigate(1),
                    child: Text(
                      'MANAGE ALL →',
                      style: BrutalTypography.mono(
                        11,
                        color: BrutalColors.accentYellow,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (activeRules.isEmpty)
                BrutalCard(
                  onTap: () => onNavigate(1),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.add_box_outlined,
                        color: BrutalColors.accentYellow,
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Clean slate — no apps sealed or limited yet. Tap to configure your own micro-timers and daily open caps.',
                          style: BrutalTypography.body(13),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 132,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: activeRules.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final rule = activeRules[index];
                      final usedOpens =
                          controller.dailyOpens[rule.packageName] ?? 0;
                      final remainingOpens =
                          (rule.dailyOpenCap - usedOpens).clamp(0, 999);
                      final isSeal = rule.mode == AppRuleMode.seal;

                      return SizedBox(
                        width: 196,
                        child: BrutalCard(
                          padding: const EdgeInsets.all(12),
                          borderColor: isSeal
                              ? BrutalColors.dangerRed
                              : BrutalColors.accentYellow,
                          onTap: () => onNavigate(1),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  BrutalBadge(
                                    label: isSeal ? 'SEAL' : 'LIMIT',
                                    backgroundColor: isSeal
                                        ? BrutalColors.dangerRed
                                        : BrutalColors.accentYellow,
                                    textColor: BrutalColors.pureBlack,
                                    borderColor: BrutalColors.pureBlack,
                                  ),
                                  const Spacer(),
                                  Text(
                                    isSeal
                                        ? 'HARD LOCK'
                                        : '${rule.sessionMinutes}M / ${rule.cooldownMinutes}M',
                                    style: BrutalTypography.mono(
                                      10,
                                      color: BrutalColors.mutedGray,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                controller
                                    .appNameFor(rule.packageName)
                                    .toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BrutalTypography.display(15),
                              ),
                              const Spacer(),
                              Text(
                                isSeal
                                    ? 'BLOCKED IN LOCKDOWN'
                                    : '$remainingOpens/${rule.dailyOpenCap} OPENS LEFT TODAY',
                                style: BrutalTypography.mono(
                                  10,
                                  color: isSeal
                                      ? BrutalColors.dangerRed
                                      : BrutalColors.accentMint,
                                ),
                              ),
                            ],
                          ),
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
  }
}

class _PrimaryGridLogo extends StatelessWidget {
  const _PrimaryGridLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: BrutalColors.pureBlack,
        border: Border.all(color: BrutalColors.starkWhite, width: 2),
      ),
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: Container(color: BrutalColors.accentYellow)),
                const SizedBox(width: 2),
                Expanded(child: Container(color: BrutalColors.accentMint)),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: Row(
              children: [
                Expanded(child: Container(color: BrutalColors.dangerRed)),
                const SizedBox(width: 2),
                Expanded(child: Container(color: BrutalColors.starkWhite)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
