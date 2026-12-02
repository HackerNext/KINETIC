import 'package:flutter/material.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import 'brutal_widgets.dart';

void showLocalInfoDialog(BuildContext context, KineticController controller) {
  final perms = controller.permissions;
  showDialog(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: BrutalColors.bgPitch,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: BrutalColors.starkWhite, width: 3),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: BrutalColors.accentMint,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: BrutalColors.pureBlack,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      '● 100% LOCAL & OFFLINE',
                      style: BrutalTypography.mono(
                        10,
                        color: BrutalColors.pureBlack,
                      ),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: const Icon(
                      Icons.close_rounded,
                      color: BrutalColors.starkWhite,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('PRIVATE BY DESIGN', style: BrutalTypography.display(20)),
              const SizedBox(height: 8),
              Text(
                'KINETIC runs completely offline on your phone. There is no cloud server, no login account, no subscription, and zero data leaves your device. Your app rules, timers, stats, and 3D cats are stored only in local storage on your phone.',
                style: BrutalTypography.body(13, color: BrutalColors.starkWhite),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: BrutalColors.surfaceCharcoal,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: perms.serviceRunning
                        ? BrutalColors.accentMint
                        : BrutalColors.accentYellow,
                    width: 2,
                  ),
                ),
                child: Text(
                  perms.serviceRunning
                      ? '● SHIELD ENGINE: RUNNING LOCALLY'
                      : '● SHIELD ENGINE: ENABLE IN GUARD TAB',
                  style: BrutalTypography.mono(
                    10,
                    color: perms.serviceRunning
                        ? BrutalColors.accentMint
                        : BrutalColors.accentYellow,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  Navigator.of(ctx).pop();
                  showHowItWorksSheet(context);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: BrutalColors.accentYellow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: BrutalColors.pureBlack, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: BrutalColors.starkWhite,
                        offset: Offset(3, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'HOW IT WORKS & WHY KINETIC WAS MADE',
                          style: BrutalTypography.mono(
                            11,
                            color: BrutalColors.pureBlack,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: BrutalColors.pureBlack,
                        size: 18,
                      ),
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

void showHowItWorksSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    backgroundColor: BrutalColors.bgPitch,
    isScrollControlled: true,
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        builder: (_, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: BrutalColors.bgPitch,
              border: Border(
                top: BorderSide(color: BrutalColors.accentYellow, width: 3),
              ),
            ),
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 36),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'HOW KINETIC WORKS',
                        style: BrutalTypography.display(22),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: const Icon(
                        Icons.close_rounded,
                        color: BrutalColors.starkWhite,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'A plain-language guide to every feature and why this app was built.',
                  style: BrutalTypography.body(13, color: BrutalColors.mutedGray),
                ),
                const SizedBox(height: 18),
                const _GuideSection(
                  badge: '01 · WHY THIS APP EXISTS',
                  accent: BrutalColors.accentYellow,
                  title: 'Built for Real Willpower Limits',
                  body:
                      'Modern apps are built by teams of engineers to grab your attention automatically. Checking your phone "for 10 seconds" breaks your focus for over 20 minutes. KINETIC was created to put friction back between an impulse and a distraction — without paywalls, cloud tracking, or fake guilt scores.',
                ),
                const SizedBox(height: 12),
                const _GuideSection(
                  badge: '02 · LIMIT vs SEAL',
                  accent: BrutalColors.accentMint,
                  title: 'Smart Friction Instead of Total Isolation',
                  body:
                      'In the Apps tab, mark any app as OPEN (normal), LIMIT (gives you an 8-second breathing pause, asks why you are opening it, and automatically closes it after a short timer followed by a cooldown), or SEAL (completely locked). You can also surgically block YouTube Shorts and Instagram Reels while still using YouTube tutorials or Instagram DMs.',
                ),
                const SizedBox(height: 12),
                const _GuideSection(
                  badge: '03 · FOCUS & DAILY TARGET',
                  accent: BrutalColors.accentYellow,
                  title: 'Focus Sessions That Actually Count',
                  body:
                      'Set a Daily Focus Target (for example, 2 hours a day) and complete sessions of whatever length you prefer (15m, 25m, 50m, etc.). Telemetry only counts real time spent focusing — cancelling a session immediately adds zero minutes and zero coins. Use Exam Allowlist mode to block every app except 4–5 study tools.',
                ),
                const SizedBox(height: 12),
                const _GuideSection(
                  badge: '04 · YOUR 3D CAT COMPANION',
                  accent: BrutalColors.accentMint,
                  title: 'Real Growth Tied to Your Consistency',
                  body:
                      'When you start your first focus session, you adopt a newborn Day-1 kitten of your chosen breed with randomized natural coat colors, unique eyes (like blue or odd-eyed), and personality. Completing focus sessions earns coins to buy water, dry food, wet food, treats, toys, beds, clothes, and age-scheduled vet vaccinations. Completing your daily target grows your cat by 1 real day — from closed-eye newborn to adult.',
                ),
                const SizedBox(height: 12),
                const _GuideSection(
                  badge: '05 · CARE WARNINGS & ACCOUNTABILITY',
                  accent: BrutalColors.dangerRed,
                  title: 'What Happens When You Skip Days',
                  body:
                      'Just like real biology, skipping days without caring for your cat makes it visibly weaker in the 3D room. When it hits its weakest stage, you get a rescue warning: if you fail to complete a focus session that day to feed it, your most-used distracting apps from yesterday are blocked for the entire next day. If you complete the rescue session in time, you save your cat — and your very next focus session automatically gets a one-time +20 to +30 minute extra discipline penalty.',
                ),
                const SizedBox(height: 12),
                const _GuideSection(
                  badge: '06 · TAMPER GUARD & EMERGENCY DOCK',
                  accent: BrutalColors.starkWhite,
                  title: 'Hard to Cheat, Safe in Emergencies',
                  body:
                      'All timers run on Android\'s tamper-proof internal uptime clock so changing the phone\'s date or time cannot unlock apps. In the Guard tab, you can enable Uninstall Protection (Device Admin), Settings blocking, and pick up to 5 Emergency Utility apps (like Phone, SMS, Camera, or UPI) that always stay usable from the bottom dock of any lock screen.',
                ),
                const SizedBox(height: 20),
                BrutalButton(
                  fullWidth: true,
                  backgroundColor: BrutalColors.accentYellow,
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'GOT IT',
                    style: BrutalTypography.mono(
                      13,
                      color: BrutalColors.pureBlack,
                    ),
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

class _GuideSection extends StatelessWidget {
  final String badge;
  final Color accent;
  final String title;
  final String body;

  const _GuideSection({
    required this.badge,
    required this.accent,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return BrutalCard(
      borderColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BrutalBadge(
            label: badge,
            backgroundColor: accent,
            textColor: BrutalColors.pureBlack,
            borderColor: BrutalColors.pureBlack,
          ),
          const SizedBox(height: 10),
          Text(title, style: BrutalTypography.display(16)),
          const SizedBox(height: 6),
          Text(body, style: BrutalTypography.body(13, color: BrutalColors.starkWhite)),
        ],
      ),
    );
  }
}
