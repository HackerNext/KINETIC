import 'package:flutter/material.dart';
import '../models/kinetic_models.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';

class AppsScreen extends StatefulWidget {
  final KineticController controller;

  const AppsScreen({super.key, required this.controller});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final surgical = widget.controller.surgicalConfig;
        final vaultLocked = widget.controller.isVaultOrFocusLocked;
        final filteredApps = widget.controller.installedApps.where((app) {
          if (_searchQuery.trim().isEmpty) return true;
          final q = _searchQuery.toLowerCase();
          return app.appName.toLowerCase().contains(q) ||
              app.packageName.toLowerCase().contains(q);
        }).toList();

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    'APPS & SURGICAL FEEDS',
                    style: BrutalTypography.display(24),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Strip short-form traps inside apps and enforce micro-sessions.',
                    style: BrutalTypography.body(
                      13,
                      color: BrutalColors.mutedGray,
                    ),
                  ),
                  if (vaultLocked) ...[
                    const SizedBox(height: 12),
                    BrutalCard(
                      backgroundColor: BrutalColors.dangerRed,
                      borderColor: BrutalColors.pureBlack,
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        '🔒 VAULT LOCK ACTIVE · TIGHTEN ONLY: You can add stricter limits or SEAL apps, but you cannot loosen caps or turn blockers OFF until Vault Lock expires.',
                        style: BrutalTypography.mono(
                          10,
                          color: BrutalColors.starkWhite,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // SURGICAL SECTION BLOCKER CARD
                  BrutalCard(
                    backgroundColor: BrutalColors.surfaceCharcoal,
                    borderColor: BrutalColors.accentYellow,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const BrutalBadge(
                              label: 'SURGICAL SECTION BLOCKER',
                              backgroundColor: BrutalColors.accentYellow,
                              textColor: BrutalColors.pureBlack,
                              borderColor: BrutalColors.pureBlack,
                            ),
                            const Spacer(),
                            Text(
                              'REAL-TIME DOM',
                              style: BrutalTypography.mono(
                                10,
                                color: BrutalColors.accentMint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _SurgicalRow(
                          title: 'BLOCK YOUTUBE SHORTS',
                          subtitle: 'Auto-ejects Shorts player & shelf instantly',
                          value: surgical.blockYoutubeShorts,
                          onChanged: (v) => widget.controller
                              .updateSurgicalConfig(
                            surgical.copyWith(blockYoutubeShorts: v),
                          ),
                        ),
                        const Divider(color: Color(0xFF2A2A2A), height: 22),
                        _SurgicalRow(
                          title: 'BLOCK INSTAGRAM REELS & EXPLORE',
                          subtitle: 'Keeps DMs usable while sealing algorithmic feeds',
                          value: surgical.blockInstagramReels,
                          onChanged: (v) => widget.controller
                              .updateSurgicalConfig(
                            surgical.copyWith(blockInstagramReels: v),
                          ),
                        ),
                        const Divider(color: Color(0xFF2A2A2A), height: 22),
                        _SurgicalRow(
                          title: 'BLOCK IN-APP BROWSERS',
                          subtitle: 'Closes embedded WebViews inside social apps',
                          value: surgical.blockInAppBrowsers,
                          onChanged: (v) => widget.controller
                              .updateSurgicalConfig(
                            surgical.copyWith(blockInAppBrowsers: v),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  Container(
                    decoration: BoxDecoration(
                      color: BrutalColors.surfaceCharcoal,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: BrutalColors.starkWhite,
                        width: 2.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: BrutalColors.starkWhite,
                          offset: Offset(3, 3),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: TextField(
                      style: BrutalTypography.mono(13),
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'SEARCH INSTALLED APPS...',
                        hintStyle: BrutalTypography.mono(
                          12,
                          color: BrutalColors.mutedGray,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: BrutalColors.accentYellow,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ]),
              ),
            ),

            if (widget.controller.loadingApps)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    color: BrutalColors.accentYellow,
                  ),
                ),
              )
            else if (filteredApps.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'NO MATCHING APPS FOUND',
                      style: BrutalTypography.mono(
                        12,
                        color: BrutalColors.mutedGray,
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverList.separated(
                  itemCount: filteredApps.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final app = filteredApps[idx];
                    final rule = widget.controller.ruleFor(app.packageName);
                    return _AppRuleCard(
                      app: app,
                      rule: rule,
                      opensToday:
                          widget.controller.dailyOpens[app.packageName] ?? 0,
                      onModeSelected: (mode) async {
                        final updated = rule.copyWith(mode: mode);
                        final ok = await widget.controller.updateAppRule(updated);
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: BrutalColors.dangerRed,
                              content: Text(
                                'VAULT LOCKED: Cannot loosen rule until lock expires.',
                                style: BrutalTypography.mono(11),
                              ),
                            ),
                          );
                          return;
                        }
                        if (mode == AppRuleMode.limit && context.mounted) {
                          _openLimitConfigSheet(context, app, updated);
                        }
                      },
                      onEditLimit: () =>
                          _openLimitConfigSheet(context, app, rule),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  void _openLimitConfigSheet(
    BuildContext context,
    InstalledAppInfo app,
    AppRule initialRule,
  ) {
    int cap = initialRule.dailyOpenCap;
    int sessionMin = initialRule.sessionMinutes;
    int cooldownMin = initialRule.cooldownMinutes;
    final locked = widget.controller.isVaultOrFocusLocked &&
        initialRule.mode == AppRuleMode.limit;
    final maxCap = locked ? initialRule.dailyOpenCap : 50;
    final maxSession = locked ? initialRule.sessionMinutes : 30;
    final minCooldown = locked ? initialRule.cooldownMinutes : 5;

    showModalBottomSheet(
      context: context,
      backgroundColor: BrutalColors.bgPitch,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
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
                  Text(
                    'LIMIT RULES · ${app.appName.toUpperCase()}',
                    style: BrutalTypography.display(18),
                  ),
                  const SizedBox(height: 18),
                  _StepperControl(
                    label: 'DAILY OPEN CAP',
                    valueText: '$cap OPENS / DAY',
                    onMinus: () =>
                        setSheetState(() => cap = (cap - 1).clamp(1, maxCap)),
                    onPlus: () =>
                        setSheetState(() => cap = (cap + 1).clamp(1, maxCap)),
                  ),
                  const SizedBox(height: 12),
                  _StepperControl(
                    label: 'AUTO-EJECT SESSION',
                    valueText: '$sessionMin MIN',
                    onMinus: () => setSheetState(
                      () => sessionMin = (sessionMin - 1).clamp(1, maxSession),
                    ),
                    onPlus: () => setSheetState(
                      () => sessionMin = (sessionMin + 1).clamp(1, maxSession),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _StepperControl(
                    label: 'POST-SESSION COOLDOWN',
                    valueText: '$cooldownMin MIN',
                    onMinus: () => setSheetState(
                      () => cooldownMin = (cooldownMin - 5).clamp(minCooldown, 120),
                    ),
                    onPlus: () => setSheetState(
                      () => cooldownMin = (cooldownMin + 5).clamp(minCooldown, 120),
                    ),
                  ),
                  const SizedBox(height: 20),
                  BrutalButton(
                    fullWidth: true,
                    backgroundColor: BrutalColors.accentYellow,
                    onPressed: () async {
                      await widget.controller.updateAppRule(
                        initialRule.copyWith(
                          mode: AppRuleMode.limit,
                          dailyOpenCap: cap,
                          sessionMinutes: sessionMin,
                          cooldownMinutes: cooldownMin,
                        ),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(
                      'SAVE FRICTION RULE',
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
          },
        );
      },
    );
  }
}

class _SurgicalRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SurgicalRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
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
        const SizedBox(width: 12),
        BrutalSwitch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _AppRuleCard extends StatelessWidget {
  final InstalledAppInfo app;
  final AppRule rule;
  final int opensToday;
  final ValueChanged<AppRuleMode> onModeSelected;
  final VoidCallback onEditLimit;

  const _AppRuleCard({
    required this.app,
    required this.rule,
    required this.opensToday,
    required this.onModeSelected,
    required this.onEditLimit,
  });

  @override
  Widget build(BuildContext context) {
    return BrutalCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: BrutalColors.bgPitch,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: BrutalColors.starkWhite, width: 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: app.iconBytes != null
                    ? Image.memory(app.iconBytes!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.apps, color: BrutalColors.starkWhite))
                    : const Icon(
                        Icons.apps,
                        color: BrutalColors.starkWhite,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BrutalTypography.body(
                        15,
                        weight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      app.packageName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BrutalTypography.mono(
                        10,
                        color: BrutalColors.mutedGray,
                      ),
                    ),
                  ],
                ),
              ),
              if (rule.mode == AppRuleMode.limit)
                GestureDetector(
                  onTap: onEditLimit,
                  child: const BrutalBadge(
                    label: 'TUNE',
                    backgroundColor: BrutalColors.accentYellow,
                    textColor: BrutalColors.pureBlack,
                    borderColor: BrutalColors.pureBlack,
                  ),
                ),
            ],
          ),
          if (rule.mode == AppRuleMode.limit) ...[
            const SizedBox(height: 8),
            Text(
              '${rule.sessionMinutes}M SESSION / ${rule.cooldownMinutes}M COOLDOWN · OPENS: $opensToday/${rule.dailyOpenCap}',
              style: BrutalTypography.mono(
                10,
                color: BrutalColors.accentYellow,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _ModeChip(
                label: 'OPEN',
                selected: rule.mode == AppRuleMode.open,
                activeBg: BrutalColors.accentMint,
                onTap: () => onModeSelected(AppRuleMode.open),
              ),
              const SizedBox(width: 8),
              _ModeChip(
                label: 'LIMIT',
                selected: rule.mode == AppRuleMode.limit,
                activeBg: BrutalColors.accentYellow,
                onTap: () => onModeSelected(AppRuleMode.limit),
              ),
              const SizedBox(width: 8),
              _ModeChip(
                label: 'SEAL',
                selected: rule.mode == AppRuleMode.seal,
                activeBg: BrutalColors.dangerRed,
                onTap: () => onModeSelected(AppRuleMode.seal),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeBg;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeBg : BrutalColors.bgPitch,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected ? BrutalColors.pureBlack : BrutalColors.starkWhite,
              width: 2,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: BrutalTypography.mono(
              11,
              color: selected ? BrutalColors.pureBlack : BrutalColors.starkWhite,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepperControl extends StatelessWidget {
  final String label;
  final String valueText;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  const _StepperControl({
    required this.label,
    required this.valueText,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: BrutalTypography.mono(11)),
              const SizedBox(height: 2),
              Text(
                valueText,
                style: BrutalTypography.mono(
                  14,
                  color: BrutalColors.accentYellow,
                ),
              ),
            ],
          ),
        ),
        BrutalButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          backgroundColor: BrutalColors.surfaceCharcoal,
          borderColor: BrutalColors.starkWhite,
          onPressed: onMinus,
          child: Text('-', style: BrutalTypography.mono(16)),
        ),
        const SizedBox(width: 10),
        BrutalButton(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          backgroundColor: BrutalColors.surfaceCharcoal,
          borderColor: BrutalColors.starkWhite,
          onPressed: onPlus,
          child: Text('+', style: BrutalTypography.mono(16)),
        ),
      ],
    );
  }
}
