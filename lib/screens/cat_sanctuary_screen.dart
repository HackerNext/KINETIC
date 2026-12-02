import 'package:flutter/material.dart';
import '../models/cat_models.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';
import '../widgets/cat_3d_viewport.dart';
import 'cat_adoption_dialog.dart';

class CatSanctuaryScreen extends StatefulWidget {
  final KineticController controller;

  const CatSanctuaryScreen({super.key, required this.controller});

  @override
  State<CatSanctuaryScreen> createState() => _CatSanctuaryScreenState();
}

class _CatSanctuaryScreenState extends State<CatSanctuaryScreen> {
  int _tabIndex = 0; // 0: CARE, 1: SHOP, 2: VET, 3: TARGET

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final cat = ctrl.activeCat;

        return Scaffold(
          backgroundColor: BrutalColors.bgPitch,
          body: SafeArea(
            child: Column(
              children: [
                // Top Header Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: BrutalColors.surfaceCharcoal,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: BrutalColors.starkWhite,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: BrutalColors.starkWhite,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '3D CAT SANCTUARY',
                          style: BrutalTypography.display(20),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: BrutalColors.accentYellow,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: BrutalColors.pureBlack,
                            width: 2.5,
                          ),
                        ),
                        child: Text(
                          '● ${ctrl.coins} COINS',
                          style: BrutalTypography.mono(
                            11,
                            color: BrutalColors.pureBlack,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Multiple Cats Switcher + Adopt Another Cat
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      ...ctrl.cats.map((c) {
                        final selected = cat?.id == c.id;
                        final critical =
                            c.weaknessStage == CatWeaknessStage.criticalWeakest;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => ctrl.selectCat(c.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? (critical
                                        ? BrutalColors.dangerRed
                                        : BrutalColors.accentMint)
                                    : BrutalColors.surfaceCharcoal,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: selected
                                      ? BrutalColors.pureBlack
                                      : BrutalColors.starkWhite,
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${c.name.toUpperCase()} · D${c.ageDays}',
                                style: BrutalTypography.mono(
                                  10,
                                  color: selected
                                      ? BrutalColors.pureBlack
                                      : BrutalColors.starkWhite,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      GestureDetector(
                        onTap: () => showCatAdoptionDialog(context, ctrl),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: BrutalColors.bgPitch,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: BrutalColors.accentYellow,
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '+ ADOPT CAT',
                            style: BrutalTypography.mono(
                              10,
                              color: BrutalColors.accentYellow,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Main Scrollable Sanctuary Content
                Expanded(
                  child: cat == null
                      ? _buildEmptyState(context, ctrl)
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Critical Biological Warning Banner
                              if (cat.weaknessStage ==
                                  CatWeaknessStage.criticalWeakest) ...[
                                BrutalCard(
                                  backgroundColor: BrutalColors.dangerRed,
                                  borderColor: BrutalColors.pureBlack,
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '⚠ WEAKEST BIOLOGICAL STAGE',
                                        style: BrutalTypography.mono(
                                          12,
                                          color: BrutalColors.starkWhite,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${cat.name} is critically weak from missed care days. Complete a Focus Session today to earn coins and feed ${cat.name} — otherwise your most-used apps from yesterday will be SEALED for the entire next day. Completing today\'s rescue session will add a one-time +20–30m penalty to your next session.',
                                        style: BrutalTypography.body(
                                          12,
                                          color: BrutalColors.starkWhite,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Interactive Real-Time 3D Cat Viewport
                              Cat3DViewport(
                                cat: cat,
                                ownedToys: ctrl.ownedToys,
                                ownedBeds: ctrl.ownedBeds,
                                height: 300,
                                onPetted: () => ctrl.petActiveCat(),
                              ),

                              const SizedBox(height: 14),

                              // Cat Identity + Genetic Traits Strip
                              BrutalCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${cat.name.toUpperCase()} · ${cat.breed.displayName.toUpperCase()}',
                                            style: BrutalTypography.display(16),
                                          ),
                                        ),
                                        BrutalBadge(
                                          label: cat.weaknessStage.label,
                                          backgroundColor: _stageColor(
                                            cat.weaknessStage,
                                          ),
                                          textColor: BrutalColors.pureBlack,
                                          borderColor: BrutalColors.pureBlack,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${cat.coat.displayName} · ${cat.eyeType.displayName} · ${cat.personality.displayName}',
                                      style: BrutalTypography.mono(
                                        10,
                                        color: BrutalColors.mutedGray,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        _VitalBar(
                                          label: 'FOOD',
                                          value: cat.hunger,
                                          color: BrutalColors.accentYellow,
                                        ),
                                        const SizedBox(width: 8),
                                        _VitalBar(
                                          label: 'WATER',
                                          value: cat.hydration,
                                          color: const Color(0xFF38BDF8),
                                        ),
                                        const SizedBox(width: 8),
                                        _VitalBar(
                                          label: 'MOOD',
                                          value: cat.mood,
                                          color: BrutalColors.accentMint,
                                        ),
                                        const SizedBox(width: 8),
                                        _VitalBar(
                                          label: 'HEALTH',
                                          value: cat.health,
                                          color: cat.health <= 30
                                              ? BrutalColors.dangerRed
                                              : BrutalColors.starkWhite,
                                        ),
                                      ],
                                    ),
                                    if (cat.dueVaccines.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        '⚠ ${cat.dueVaccines.length} VET VACCINATION(S) DUE — OPEN VET TAB',
                                        style: BrutalTypography.mono(
                                          10,
                                          color: BrutalColors.accentYellow,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // 4 Sub-Tabs: CARE | SHOP | VET | TARGET
                              Row(
                                children: [
                                  _SubTabBtn(
                                    label: 'FEED',
                                    selected: _tabIndex == 0,
                                    onTap: () => setState(() => _tabIndex = 0),
                                  ),
                                  const SizedBox(width: 6),
                                  _SubTabBtn(
                                    label: 'SHOP',
                                    selected: _tabIndex == 1,
                                    onTap: () => setState(() => _tabIndex = 1),
                                  ),
                                  const SizedBox(width: 6),
                                  _SubTabBtn(
                                    label: 'VET',
                                    selected: _tabIndex == 2,
                                    onTap: () => setState(() => _tabIndex = 2),
                                  ),
                                  const SizedBox(width: 6),
                                  _SubTabBtn(
                                    label: 'TARGET',
                                    selected: _tabIndex == 3,
                                    onTap: () => setState(() => _tabIndex = 3),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 14),

                              if (_tabIndex == 0) _buildFeedTab(context, ctrl, cat),
                              if (_tabIndex == 1) _buildShopTab(context, ctrl, cat),
                              if (_tabIndex == 2) _buildVetTab(context, ctrl, cat),
                              if (_tabIndex == 3) _buildTargetTab(context, ctrl),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, KineticController ctrl) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: BrutalCard(
          borderColor: BrutalColors.accentYellow,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.pets_rounded,
                color: BrutalColors.accentYellow,
                size: 46,
              ),
              const SizedBox(height: 12),
              Text('NO CAT ADOPTED YET', style: BrutalTypography.display(20)),
              const SizedBox(height: 8),
              Text(
                'Start your first Focus Session to adopt a Day-1 newborn kitten, or adopt one right now to begin raising your companion.',
                textAlign: TextAlign.center,
                style: BrutalTypography.body(13, color: BrutalColors.mutedGray),
              ),
              const SizedBox(height: 18),
              BrutalButton(
                fullWidth: true,
                backgroundColor: BrutalColors.accentYellow,
                onPressed: () => showCatAdoptionDialog(context, ctrl),
                child: Text(
                  'ADOPT YOUR FIRST CAT →',
                  style: BrutalTypography.mono(
                    13,
                    color: BrutalColors.pureBlack,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeedTab(
    BuildContext context,
    KineticController ctrl,
    CatProfile cat,
  ) {
    final consumables = CatStoreCatalog.items
        .where((i) => i.category.isConsumable)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BUY & FEED WATER, DRY FOOD, WET FOOD & TREATS',
          style: BrutalTypography.mono(10, color: BrutalColors.mutedGray),
        ),
        const SizedBox(height: 10),
        ...consumables.map((item) {
          final canAfford = ctrl.coins >= item.price;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BrutalCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: BrutalColors.bgPitch,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: BrutalColors.accentYellow,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      item.icon,
                      color: BrutalColors.accentYellow,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.category.label} · ${item.name}',
                          style: BrutalTypography.mono(11),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.description,
                          style: BrutalTypography.body(
                            11,
                            color: BrutalColors.mutedGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  BrutalButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    backgroundColor: canAfford
                        ? BrutalColors.accentMint
                        : const Color(0xFF2B2B2B),
                    borderColor: canAfford
                        ? BrutalColors.pureBlack
                        : BrutalColors.mutedGray,
                    onPressed: canAfford
                        ? () async {
                            await ctrl.buyAndFeedItem(item);
                          }
                        : null,
                    child: Text(
                      '${item.price}C',
                      style: BrutalTypography.mono(
                        11,
                        color: canAfford
                            ? BrutalColors.pureBlack
                            : BrutalColors.mutedGray,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildShopTab(
    BuildContext context,
    KineticController ctrl,
    CatProfile cat,
  ) {
    final durables = CatStoreCatalog.items
        .where((i) => !i.category.isConsumable)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TOYS, 3D BEDS & WEARABLE CLOTHES',
          style: BrutalTypography.mono(10, color: BrutalColors.mutedGray),
        ),
        const SizedBox(height: 10),
        ...durables.map((item) {
          final owned = ctrl.isDurableOwned(item.id);
          final equipped = item.category == StoreCategory.clothes &&
              cat.equippedClothingId == item.id;
          final canAfford = ctrl.coins >= item.price;

          String btnLabel;
          Color btnBg;
          VoidCallback? action;

          if (owned && item.category == StoreCategory.clothes) {
            btnLabel = equipped ? 'REMOVE' : 'WEAR';
            btnBg = equipped
                ? BrutalColors.surfaceCharcoal
                : BrutalColors.accentMint;
            action = () => ctrl.toggleClothingOnActiveCat(item.id);
          } else if (owned) {
            btnLabel = 'OWNED';
            btnBg = BrutalColors.accentMint;
            action = null;
          } else {
            btnLabel = '${item.price}C';
            btnBg = canAfford
                ? BrutalColors.accentYellow
                : const Color(0xFF2B2B2B);
            action = canAfford ? () => ctrl.buyDurableItem(item) : null;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BrutalCard(
              padding: const EdgeInsets.all(12),
              borderColor:
                  owned ? BrutalColors.accentMint : BrutalColors.starkWhite,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: BrutalColors.bgPitch,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: owned
                            ? BrutalColors.accentMint
                            : BrutalColors.starkWhite,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      item.icon,
                      color: owned
                          ? BrutalColors.accentMint
                          : BrutalColors.starkWhite,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.category.label} · ${item.name}',
                          style: BrutalTypography.mono(11),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.description,
                          style: BrutalTypography.body(
                            11,
                            color: BrutalColors.mutedGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  BrutalButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    backgroundColor: btnBg,
                    borderColor: equipped
                        ? BrutalColors.starkWhite
                        : BrutalColors.pureBlack,
                    onPressed: action,
                    child: Text(
                      btnLabel,
                      style: BrutalTypography.mono(
                        10,
                        color: equipped
                            ? BrutalColors.starkWhite
                            : (action != null || owned
                                ? BrutalColors.pureBlack
                                : BrutalColors.mutedGray),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildVetTab(
    BuildContext context,
    KineticController ctrl,
    CatProfile cat,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FELINE VACCINATION SCHEDULE & VET VISITS',
          style: BrutalTypography.mono(10, color: BrutalColors.mutedGray),
        ),
        const SizedBox(height: 10),
        ...VetCatalog.procedures.map((proc) {
          final done = !proc.isRepeatable &&
              cat.completedVaccines.contains(proc.id);
          final unlocked = cat.ageDays >= proc.requiredAgeDays;
          final canAfford = ctrl.coins >= proc.cost;

          String badgeText;
          Color btnColor;
          VoidCallback? onTap;

          if (done) {
            badgeText = 'DONE';
            btnColor = BrutalColors.accentMint;
            onTap = null;
          } else if (!unlocked) {
            badgeText = 'DAY ${proc.requiredAgeDays}';
            btnColor = const Color(0xFF2B2B2B);
            onTap = null;
          } else {
            badgeText = '${proc.cost}C';
            btnColor = canAfford
                ? BrutalColors.accentYellow
                : const Color(0xFF2B2B2B);
            onTap = canAfford ? () => ctrl.performVetProcedure(proc) : null;
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BrutalCard(
              padding: const EdgeInsets.all(12),
              borderColor: done
                  ? BrutalColors.accentMint
                  : (unlocked && !proc.isRepeatable
                      ? BrutalColors.accentYellow
                      : BrutalColors.starkWhite),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(proc.name, style: BrutalTypography.mono(11)),
                        const SizedBox(height: 3),
                        Text(
                          proc.description,
                          style: BrutalTypography.body(
                            11,
                            color: BrutalColors.mutedGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  BrutalButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    backgroundColor: btnColor,
                    onPressed: onTap,
                    child: Text(
                      badgeText,
                      style: BrutalTypography.mono(
                        10,
                        color: (done || (unlocked && canAfford))
                            ? BrutalColors.pureBlack
                            : BrutalColors.mutedGray,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTargetTab(BuildContext context, KineticController ctrl) {
    final pct = (ctrl.todayFocusMinutes / ctrl.dailyTargetMinutes.clamp(1, 1000))
        .clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BrutalCard(
          borderColor: BrutalColors.accentYellow,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DAILY FOCUS TARGET', style: BrutalTypography.mono(12)),
              const SizedBox(height: 4),
              Text(
                'Complete sessions of any length totaling your daily target to grow your cat by +1 real day.',
                style: BrutalTypography.body(12, color: BrutalColors.mutedGray),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TODAY: ${formatHoursMinutes(ctrl.todayFocusMinutes)}',
                    style: BrutalTypography.mono(
                      12,
                      color: BrutalColors.accentMint,
                    ),
                  ),
                  Text(
                    'TARGET: ${formatHoursMinutes(ctrl.dailyTargetMinutes)}',
                    style: BrutalTypography.mono(
                      12,
                      color: BrutalColors.accentYellow,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 16,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: BrutalColors.bgPitch,
                  border: Border.all(color: BrutalColors.starkWhite, width: 2),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: pct,
                  child: Container(color: BrutalColors.accentMint),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [60, 120, 180, 240, 300, 360].map((mins) {
                  final selected = ctrl.dailyTargetMinutes == mins;
                  return GestureDetector(
                    onTap: () => ctrl.setDailyTargetMinutes(mins),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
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
                        formatHoursMinutes(mins),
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
            ],
          ),
        ),
        const SizedBox(height: 12),
        BrutalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('COIN REWARD RATES', style: BrutalTypography.mono(11)),
              const SizedBox(height: 8),
              Text(
                '• 1–29 min completed session: 2 coins / min\n'
                '• 30–59 min completed session: 2.5 coins / min\n'
                '• 60+ min deep session: 3 coins / min\n'
                '• Full Daily Target hit: +40 bonus coins & +1 Day Cat Growth\n'
                '• Ending early: 0 coins (no partial coin farming)',
                style: BrutalTypography.body(12, color: BrutalColors.mutedGray),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _stageColor(CatWeaknessStage stage) {
    switch (stage) {
      case CatWeaknessStage.healthy:
        return BrutalColors.accentMint;
      case CatWeaknessStage.tired:
        return BrutalColors.accentYellow;
      case CatWeaknessStage.weak:
        return const Color(0xFFFB923C);
      case CatWeaknessStage.criticalWeakest:
        return BrutalColors.dangerRed;
    }
  }
}

class _VitalBar extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _VitalBar({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: BrutalTypography.mono(8, color: BrutalColors.mutedGray),
              ),
              Text('$value', style: BrutalTypography.mono(9, color: color)),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: BrutalColors.bgPitch,
              border: Border.all(color: BrutalColors.starkWhite, width: 1.5),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (value / 100.0).clamp(0.0, 1.0),
              child: Container(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubTabBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubTabBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? BrutalColors.accentYellow
                : BrutalColors.surfaceCharcoal,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color:
                  selected ? BrutalColors.pureBlack : BrutalColors.starkWhite,
              width: 2,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: BrutalTypography.mono(
              11,
              color:
                  selected ? BrutalColors.pureBlack : BrutalColors.starkWhite,
            ),
          ),
        ),
      ),
    );
  }
}
