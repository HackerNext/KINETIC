import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../state/kinetic_controller.dart';
import '../theme/brutal_theme.dart';
import '../widgets/brutal_widgets.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';

class KineticSplashScreen extends StatefulWidget {
  final KineticController controller;

  const KineticSplashScreen({super.key, required this.controller});

  @override
  State<KineticSplashScreen> createState() => _KineticSplashScreenState();
}

class _KineticSplashScreenState extends State<KineticSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _blocksSnap;
  late final Animation<double> _logoSlam;
  late final Animation<double> _highlightWipe;
  late final Animation<double> _bootBar;
  late final Animation<double> _exitScale;

  @override
  void initState() {
    super.initState();

    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1950),
    );

    _blocksSnap = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.0, 0.36, curve: Curves.easeOutBack),
    );
    _logoSlam = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.24, 0.56, curve: Curves.easeOutCubic),
    );
    _highlightWipe = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.45, 0.72, curve: Curves.easeInOutCubic),
    );
    _bootBar = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.55, 0.90, curve: Curves.easeOutQuart),
    );
    _exitScale = CurvedAnimation(
      parent: _anim,
      curve: const Interval(0.88, 1.0, curve: Curves.easeInCubic),
    );

    _anim.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        final nextScreen = widget.controller.hasCompletedOnboarding
            ? MainShell(controller: widget.controller)
            : OnboardingScreen(controller: widget.controller);

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 340),
            pageBuilder: (_, __, ___) => nextScreen,
            transitionsBuilder: (_, animation, __, child) {
              final curved = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              );
              return FadeTransition(
                opacity: curved,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.04),
                    end: Offset.zero,
                  ).animate(curved),
                  child: child,
                ),
              );
            },
          ),
        );
      }
    });

    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BrutalColors.bgPitch,
      body: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final snap = _blocksSnap.value.clamp(0.0, 1.2);
          final spread = (1.0 - snap) * 44.0;
          final slamOffset = (1.0 - _logoSlam.value) * 32.0;
          final slamOpacity = _logoSlam.value.clamp(0.0, 1.0);
          final exitFade = (1.0 - _exitScale.value).clamp(0.0, 1.0);

          return Opacity(
            opacity: exitFade,
            child: Stack(
              children: [
                // Subtle diagonal hazard stripe backdrop band
                Positioned.fill(
                  child: CustomPaint(
                    painter: const HazardStripePainter(
                      stripeColor: Color.fromRGBO(252, 211, 77, 0.045),
                      stripeWidth: 16,
                      gapWidth: 26,
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Spacer(),

                        // 4-Square Neo-Brutalist Emblem snapping into lock
                        Transform.rotate(
                          angle: (1.0 - snap.clamp(0.0, 1.0)) * (-math.pi / 6),
                          child: Container(
                            width: 84,
                            height: 84,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: BrutalColors.pureBlack,
                              border: Border.all(
                                color: BrutalColors.starkWhite,
                                width: 3,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: BrutalColors.starkWhite,
                                  offset: Offset(5, 5),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  left: -spread,
                                  top: -spread,
                                  child: _EmblemTile(
                                    color: BrutalColors.accentYellow,
                                  ),
                                ),
                                Positioned(
                                  right: -spread,
                                  top: -spread,
                                  child: _EmblemTile(
                                    color: BrutalColors.accentMint,
                                  ),
                                ),
                                Positioned(
                                  left: -spread,
                                  bottom: -spread,
                                  child: _EmblemTile(
                                    color: BrutalColors.dangerRed,
                                  ),
                                ),
                                Positioned(
                                  right: -spread,
                                  bottom: -spread,
                                  child: _EmblemTile(
                                    color: BrutalColors.starkWhite,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Wordmark Slam + Yellow Highlighter Wipe
                        Transform.translate(
                          offset: Offset(0, slamOffset),
                          child: Opacity(
                            opacity: slamOpacity,
                            child: Column(
                              children: [
                                Text(
                                  'KINETIC',
                                  style: BrutalTypography.display(48),
                                ),
                                const SizedBox(height: 10),
                                ClipRect(
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    widthFactor:
                                        _highlightWipe.value.clamp(0.01, 1.0),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: BrutalColors.accentYellow,
                                        border: Border.all(
                                          color: BrutalColors.pureBlack,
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
                                      child: Text(
                                        'OWN YOUR ATTENTION.',
                                        style: BrutalTypography.mono(
                                          12,
                                          color: BrutalColors.pureBlack,
                                          weight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Tactile Monospace Boot Bar
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '● LOCAL SHIELD ENGINE',
                                  style: BrutalTypography.mono(
                                    10,
                                    color: BrutalColors.accentMint,
                                  ),
                                ),
                                Text(
                                  '${(_bootBar.value * 100).round()}%',
                                  style: BrutalTypography.mono(
                                    10,
                                    color: BrutalColors.accentYellow,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: 14,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: BrutalColors.surfaceCharcoal,
                                border: Border.all(
                                  color: BrutalColors.starkWhite,
                                  width: 2.5,
                                ),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: _bootBar.value.clamp(0.0, 1.0),
                                child: Container(
                                  color: BrutalColors.accentYellow,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '100% OFFLINE · ZERO CLOUD · ZERO TELEMETRY',
                              style: BrutalTypography.mono(
                                9,
                                color: BrutalColors.mutedGray,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmblemTile extends StatelessWidget {
  final Color color;

  const _EmblemTile({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: BrutalColors.pureBlack, width: 2),
      ),
    );
  }
}
