import 'package:flutter/material.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';
import 'main_shell.dart';

class _OnboardingCardData {
  final String tag;
  final String bigFigure;
  final String figureUnit;
  final String headline;
  final String body;
  final String subStatLabel;
  final String subStatValue;
  final Color accentColor;
  final IconData icon;

  const _OnboardingCardData({
    required this.tag,
    required this.bigFigure,
    required this.figureUnit,
    required this.headline,
    required this.body,
    required this.subStatLabel,
    required this.subStatValue,
    required this.accentColor,
    required this.icon,
  });
}

class OnboardingScreen extends StatefulWidget {
  final KineticController controller;

  const OnboardingScreen({super.key, required this.controller});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingCardData> _cards = [
    _OnboardingCardData(
      tag: 'FACT 01 / 04 · ATTENTION RESIDUE',
      bigFigure: '23m 15s',
      figureUnit: 'TO FULLY REFOCUS',
      headline: 'ONE QUICK CHECK SHATTERS DEEP WORK.',
      body:
          'Research from UC Irvine shows that after a single phone interruption, your brain takes over 23 minutes to return to the same depth of focus. Even a 10-second glance leaves cognitive residue behind.',
      subStatLabel: 'AVERAGE DAILY PICKUPS',
      subStatValue: '96+ CHECKS / DAY',
      accentColor: BrutalColors.accentYellow,
      icon: Icons.bolt_rounded,
    ),
    _OnboardingCardData(
      tag: 'FACT 02 / 04 · INFINITE SCROLL',
      bigFigure: '60+ HRS',
      figureUnit: 'LOST EVERY MONTH',
      headline: 'SHORT-FORM FEEDS HIJACK YOUR AUTOPILOT.',
      body:
          'Variable-reward loops inside Shorts, Reels, and Explore tabs are engineered to bypass willpower. Turning "just 2 minutes" into 2 hours a day silently drains nearly a full waking month every year.',
      subStatLabel: 'SURGICAL COUNTERMEASURE',
      subStatValue: 'BLOCK FEEDS · KEEP TOOLS',
      accentColor: BrutalColors.dangerRed,
      icon: Icons.block_rounded,
    ),
    _OnboardingCardData(
      tag: 'FACT 03 / 04 · PROCRASTINATION SCIENCE',
      bigFigure: '8 SEC',
      figureUnit: 'BREAKS THE IMPULSE',
      headline: 'PROCRASTINATION IS MOOD REPAIR, NOT LAZINESS.',
      body:
          'Behavioral studies show we grab our phones to escape friction and discomfort on hard tasks. Inserting a deliberate 8-second breathing pause interrupts the reflex before dopamine takes the wheel.',
      subStatLabel: 'MINDFUL FRICTION EFFECT',
      subStatValue: 'RETURN TO WORK ON AUTOPILOT',
      accentColor: BrutalColors.accentMint,
      icon: Icons.self_improvement_rounded,
    ),
    _OnboardingCardData(
      tag: 'FACT 04 / 04 · CLEAN SLATE',
      bigFigure: '100%',
      figureUnit: 'OFFLINE & YOURS',
      headline: 'ZERO CLOUD. ZERO FAKE DATA. TOTAL CONTROL.',
      body:
          'KINETIC starts completely clean — no preloaded rules, no dummy stats, no accounts. Configure only the apps, micro-timers, surgical blockers, and Exam Allowlists you want, protected by Android\'s monotonic clock.',
      subStatLabel: 'STORAGE ENGINE',
      subStatValue: 'LOCAL SQLITE + KERNEL CLOCK',
      accentColor: BrutalColors.accentYellow,
      icon: Icons.shield_rounded,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await widget.controller.completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, __, ___) => MainShell(controller: widget.controller),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _nextOrFinish() {
    if (_currentPage < _cards.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _currentPage == _cards.length - 1;

    return Scaffold(
      backgroundColor: BrutalColors.bgPitch,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar: Brand + Skip
              Row(
                children: [
                  Text('KINETIC', style: BrutalTypography.display(20)),
                  const SizedBox(width: 8),
                  const BrutalBadge(
                    label: 'BRIEFING',
                    backgroundColor: BrutalColors.surfaceCharcoal,
                    textColor: BrutalColors.accentYellow,
                    borderColor: BrutalColors.accentYellow,
                  ),
                  const Spacer(),
                  if (!isLast)
                    GestureDetector(
                      onTap: _finishOnboarding,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Text(
                          'SKIP →',
                          style: BrutalTypography.mono(
                            12,
                            color: BrutalColors.mutedGray,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              // 4 Segmented Brutalist Progress Blocks
              Row(
                children: List.generate(_cards.length, (i) {
                  final bool active = i == _currentPage;
                  final bool seen = i < _currentPage;
                  return Expanded(
                    child: Container(
                      height: 10,
                      margin: EdgeInsets.only(
                        right: i == _cards.length - 1 ? 0 : 8,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? BrutalColors.accentYellow
                            : (seen
                                ? BrutalColors.accentMint
                                : BrutalColors.surfaceCharcoal),
                        border: Border.all(
                          color: BrutalColors.starkWhite,
                          width: 2,
                        ),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 20),

              // Swipeable 4 Fact Cards
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _cards.length,
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6, bottom: 8),
                      child: _FactCard(data: _cards[index]),
                    );
                  },
                ),
              ),

              const SizedBox(height: 12),

              // Swipe Hint + Primary CTA
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isLast ? 'READY FOR CLEAN LAUNCH' : '← SWIPE CARDS →',
                    style: BrutalTypography.mono(
                      10,
                      color: BrutalColors.mutedGray,
                    ),
                  ),
                  Text(
                    '0${_currentPage + 1} / 0${_cards.length}',
                    style: BrutalTypography.mono(
                      11,
                      color: BrutalColors.starkWhite,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              BrutalButton(
                fullWidth: true,
                backgroundColor: isLast
                    ? BrutalColors.accentMint
                    : BrutalColors.accentYellow,
                borderColor: BrutalColors.pureBlack,
                shadowColor: BrutalColors.starkWhite,
                onPressed: _nextOrFinish,
                child: Text(
                  isLast ? 'ENTER KINETIC →' : 'NEXT FACT →',
                  style: BrutalTypography.mono(
                    14,
                    color: BrutalColors.pureBlack,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FactCard extends StatelessWidget {
  final _OnboardingCardData data;

  const _FactCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: BrutalColors.surfaceCharcoal,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BrutalColors.starkWhite, width: 3),
        boxShadow: const [
          BoxShadow(
            color: BrutalColors.starkWhite,
            offset: Offset(5, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Accent Stat Banner with subtle Hazard Stripes
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: data.accentColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(11),
              ),
              border: const Border(
                bottom: BorderSide(color: BrutalColors.pureBlack, width: 3),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(11),
              ),
              child: CustomPaint(
                painter: const HazardStripePainter(),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: BrutalColors.pureBlack,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                data.tag,
                                style: BrutalTypography.mono(
                                  10,
                                  color: BrutalColors.starkWhite,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: BrutalColors.starkWhite,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: BrutalColors.pureBlack,
                                width: 2.5,
                              ),
                            ),
                            child: Icon(
                              data.icon,
                              color: BrutalColors.pureBlack,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        data.bigFigure,
                        style: BrutalTypography.display(
                          46,
                          color: BrutalColors.pureBlack,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data.figureUnit,
                        style: BrutalTypography.mono(
                          13,
                          color: BrutalColors.pureBlack,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Bottom Explanation & Secondary Stat Box
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.headline,
                    style: BrutalTypography.display(20),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Text(
                        data.body,
                        style: BrutalTypography.body(
                          14,
                          color: BrutalColors.starkWhite,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BrutalColors.bgPitch,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: data.accentColor,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            data.subStatLabel,
                            style: BrutalTypography.mono(
                              10,
                              color: BrutalColors.mutedGray,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          data.subStatValue,
                          style: BrutalTypography.mono(
                            11,
                            color: data.accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
