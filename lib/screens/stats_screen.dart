import 'package:flutter/material.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';

class StatsScreen extends StatelessWidget {
  final KineticController controller;

  const StatsScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final focusMins = controller.todayFocusMinutes;
        final scrollMins = controller.totalScrollMinutesToday;
        final hasAnyTime = focusMins > 0 || scrollMins > 0;
        final totalMins = (focusMins + scrollMins).clamp(1, 100000);
        final focusRatio = focusMins / totalMins;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text('LOCAL TELEMETRY', style: BrutalTypography.display(22))),
                  const SizedBox(width: 8),
                  const BrutalBadge(
                    label: 'SQLITE · ON-DEVICE',
                    backgroundColor: BrutalColors.surfaceCharcoal,
                    textColor: BrutalColors.accentMint,
                    borderColor: BrutalColors.accentMint,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // IMPULSES DEFLECTED MINT COUNTER CARD
              BrutalCard(
                backgroundColor: BrutalColors.accentMint,
                borderColor: BrutalColors.pureBlack,
                borderWidth: 3,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'IMPULSES DEFLECTED',
                            style: BrutalTypography.mono(
                              12,
                              color: BrutalColors.pureBlack,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${controller.impulsesDeflectedToday} TODAY',
                            style: BrutalTypography.display(
                              32,
                              color: BrutalColors.pureBlack,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'LIFETIME TOTAL: ${controller.impulsesDeflectedTotal} RETURN-TO-WORK WINS',
                            style: BrutalTypography.mono(
                              10,
                              color: BrutalColors.pureBlack,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: BrutalColors.pureBlack,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: BrutalColors.accentMint,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // OBJECTIVE FOCUS VS. SCROLL BAR
              BrutalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FOCUS VS. SCROLL (TODAY)',
                      style: BrutalTypography.mono(12),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 28,
                      decoration: BoxDecoration(
                        color: BrutalColors.bgPitch,
                        border: Border.all(
                          color: BrutalColors.starkWhite,
                          width: 2.5,
                        ),
                      ),
                      child: !hasAnyTime
                          ? Center(
                              child: Text(
                                'NO ACTIVITY RECORDED YET',
                                style: BrutalTypography.mono(
                                  10,
                                  color: BrutalColors.mutedGray,
                                ),
                              ),
                            )
                          : Row(
                              children: [
                                if (focusMins > 0)
                                  Expanded(
                                    flex:
                                        (focusRatio * 100).round().clamp(1, 100),
                                    child: Container(
                                      color: BrutalColors.accentYellow,
                                    ),
                                  ),
                                if (scrollMins > 0)
                                  Expanded(
                                    flex: ((1 - focusRatio) * 100)
                                        .round()
                                        .clamp(1, 100),
                                    child: Container(
                                      color: BrutalColors.dangerRed,
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '■ FOCUS: ${focusMins}M',
                          style: BrutalTypography.mono(
                            12,
                            color: BrutalColors.accentYellow,
                          ),
                        ),
                        Text(
                          '■ SCREEN: ${scrollMins}M',
                          style: BrutalTypography.mono(
                            12,
                            color: BrutalColors.dangerRed,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              Text(
                'PER-APP USAGE BREAKDOWN (TODAY)',
                style: BrutalTypography.mono(12),
              ),
              const SizedBox(height: 12),

              if (controller.usageStats.isEmpty)
                BrutalCard(
                  child: Text(
                    'No local usage recorded yet. Grant Usage Access in the Guard tab to read real foreground app time on your device.',
                    style: BrutalTypography.body(
                      13,
                      color: BrutalColors.mutedGray,
                    ),
                  ),
                )
              else
                ...controller.usageStats.map((item) {
                  final maxSec =
                      controller.usageStats.first.seconds.clamp(1, 86400);
                  final pct = (item.seconds / maxSec).clamp(0.05, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BrutalCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.appName.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: BrutalTypography.mono(12),
                                ),
                              ),
                              Text(
                                '${item.minutes}M',
                                style: BrutalTypography.mono(
                                  12,
                                  color: BrutalColors.accentYellow,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          FractionallySizedBox(
                            widthFactor: pct,
                            child: Container(
                              height: 8,
                              color: BrutalColors.accentYellow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
