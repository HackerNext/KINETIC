import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/cat_models.dart';
import '../theme/brutal_theme.dart';

class Cat3DViewport extends StatefulWidget {
  final CatProfile cat;
  final List<String> ownedToys;
  final List<String> ownedBeds;
  final VoidCallback? onPetted;
  final double height;
  final bool compact;

  const Cat3DViewport({
    super.key,
    required this.cat,
    required this.ownedToys,
    required this.ownedBeds,
    this.onPetted,
    this.height = 350,
    this.compact = false,
  });

  @override
  State<Cat3DViewport> createState() => _Cat3DViewportState();
}

class _Cat3DViewportState extends State<Cat3DViewport> {
  late final WebViewController _webController;
  Timer? _behaviorTimer;
  final math.Random _rng = math.Random();

  CatActivity _activity = CatActivity.newbornNest;
  bool _petMode = false;
  bool _pageLoaded = false;
  String _cameraRoom = 'follow';

  @override
  void initState() {
    super.initState();
    _pickNextBehavior(notify: false);

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF1B1714))
      ..addJavaScriptChannel(
        'KineticCatChannel',
        onMessageReceived: (msg) {
          if (msg.message == 'pet') {
            HapticFeedback.lightImpact();
            if (mounted &&
                widget.cat.ageDays > 10 &&
                widget.cat.weaknessStage != CatWeaknessStage.criticalWeakest) {
              setState(() => _activity = CatActivity.purring);
            }
            widget.onPetted?.call();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _pageLoaded = true;
            _pushStateToWebGL();
          },
        ),
      )
      ..loadFlutterAsset('assets/cat3d/index.html');

    // Autonomous feline behavior transitions every 10 seconds
    _behaviorTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _pickNextBehavior(notify: true),
    );
  }

  @override
  void didUpdateWidget(covariant Cat3DViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cat.weaknessStage == CatWeaknessStage.criticalWeakest ||
        widget.cat.weaknessStage == CatWeaknessStage.weak) {
      _activity = CatActivity.weak;
    } else if (widget.cat.ageDays <= 10) {
      _activity = CatActivity.newbornNest;
    }
    _pushStateToWebGL();
  }

  @override
  void dispose() {
    _behaviorTimer?.cancel();
    super.dispose();
  }

  String _colorHex(Color c) {
    final r =
        (c.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g =
        (c.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b =
        (c.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  void _pickNextBehavior({required bool notify}) {
    final weakness = widget.cat.weaknessStage;
    CatActivity chosen;

    if (weakness == CatWeaknessStage.criticalWeakest ||
        weakness == CatWeaknessStage.weak) {
      chosen = CatActivity.weak;
    } else if (widget.cat.ageDays <= 10) {
      // Real Day 1-10 newborn kitten stays curled in its warm nesting basket
      chosen = CatActivity.newbornNest;
    } else if (widget.cat.ageDays <= 21) {
      // Days 11-21 neonatal kitten mostly naps or sits quietly near the nest
      chosen = _rng.nextDouble() < 0.65
          ? CatActivity.sleeping
          : CatActivity.sitting;
    } else {
      // Full realistic randomized feline daily behaviors across the 3-room house!
      final weights = <CatActivity, double>{
        CatActivity.sitting: 3.0,
        CatActivity.sleeping: 2.8,
        CatActivity.walking: 1.5,
        CatActivity.grooming: 1.8,
        CatActivity.eating: widget.cat.hunger < 70 ? 2.4 : 1.0,
        CatActivity.drinking: widget.cat.hydration < 70 ? 2.4 : 1.0,
        CatActivity.zoomies: 1.1,
        if (widget.ownedToys.isNotEmpty) CatActivity.playing: 2.6,
      };
      switch (widget.cat.personality) {
        case CatPersonality.sleepyhead:
          weights[CatActivity.sleeping] =
              (weights[CatActivity.sleeping] ?? 1) + 2.6;
          break;
        case CatPersonality.zoomieGoblin:
          weights[CatActivity.zoomies] =
              (weights[CatActivity.zoomies] ?? 1) + 2.6;
          break;
        case CatPersonality.playful:
          if (widget.ownedToys.isNotEmpty) {
            weights[CatActivity.playing] =
                (weights[CatActivity.playing] ?? 1) + 2.6;
          } else {
            weights[CatActivity.zoomies] =
                (weights[CatActivity.zoomies] ?? 1) + 1.4;
          }
          break;
        case CatPersonality.curious:
          weights[CatActivity.walking] =
              (weights[CatActivity.walking] ?? 1) + 1.8;
          weights[CatActivity.sitting] =
              (weights[CatActivity.sitting] ?? 1) + 1.4;
          break;
        case CatPersonality.cuddly:
          weights[CatActivity.grooming] =
              (weights[CatActivity.grooming] ?? 1) + 1.6;
          weights[CatActivity.sitting] =
              (weights[CatActivity.sitting] ?? 1) + 1.4;
          break;
      }

      final totalW = weights.values.fold<double>(0, (a, b) => a + b);
      double r = _rng.nextDouble() * totalW;
      chosen = CatActivity.sitting;
      for (final entry in weights.entries) {
        r -= entry.value;
        if (r <= 0) {
          chosen = entry.key;
          break;
        }
      }
    }

    if (notify && mounted) {
      setState(() => _activity = chosen);
      _pushStateToWebGL();
    } else {
      _activity = chosen;
    }
  }

  void _pushStateToWebGL() {
    if (!mounted || !_pageLoaded) return;
    final payload = {
      'name': widget.cat.name,
      'breed': widget.cat.breed.name,
      'coat': widget.cat.coat.name,
      'baseHex': _colorHex(widget.cat.coat.baseColor),
      'accentHex': _colorHex(widget.cat.coat.accentColor),
      'bellyHex': _colorHex(widget.cat.coat.bellyColor),
      'noseHex': _colorHex(widget.cat.coat.noseColor),
      'leftEyeHex': _colorHex(widget.cat.eyeType.leftEyeColor),
      'rightEyeHex': _colorHex(widget.cat.eyeType.rightEyeColor),
      'fluffFactor': widget.cat.breed.fluffFactor,
      'hasFoldedEars': widget.cat.breed.hasFoldedEars,
      'hasLynxTufts': widget.cat.breed.hasLynxTufts,
      'hasFlatSnout': widget.cat.breed.hasFlatSnout,
      'ageDays': widget.cat.ageDays,
      'growthScale': widget.cat.biologicalGrowthScale,
      'weakness': widget.cat.weaknessStage.name,
      'hunger': widget.cat.hunger,
      'hydration': widget.cat.hydration,
      'mood': widget.cat.mood,
      'health': widget.cat.health,
      'clothingId': widget.cat.equippedClothingId ?? '',
      'ownedToys': widget.ownedToys,
      'ownedBeds': widget.ownedBeds,
      'activity': _activity.name,
      'petMode': _petMode,
      'cameraRoom': _cameraRoom,
    };
    try {
      final encoded = jsonEncode(jsonEncode(payload));
      _webController.runJavaScript('window.updateCatState($encoded);');
    } catch (_) {}
  }

  void _selectRoom(String room) {
    setState(() => _cameraRoom = room);
    if (mounted && _pageLoaded) {
      try {
        _webController.runJavaScript("window.setCameraRoom('$room');");
      } catch (_) {}
    }
  }

  void _petButtonTap() {
    HapticFeedback.lightImpact();
    if (mounted && _pageLoaded) {
      try {
        _webController.runJavaScript('window.triggerPetFromFlutter();');
      } catch (_) {}
    }
    if (widget.cat.ageDays > 10 &&
        widget.cat.weaknessStage != CatWeaknessStage.criticalWeakest) {
      setState(() => _activity = CatActivity.purring);
    }
    widget.onPetted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final weakness = widget.cat.weaknessStage;
    final isCritical = weakness == CatWeaknessStage.criticalWeakest;

    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1B1714),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCritical ? BrutalColors.dangerRed : BrutalColors.starkWhite,
          width: 3,
        ),
        boxShadow: const [
          BoxShadow(
            color: BrutalColors.starkWhite,
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Real GPU-Accelerated WebGL 3D Multi-Room House & Cat
          Positioned.fill(
            child: WebViewWidget(
              controller: _webController,
              gestureRecognizers: {
                Factory<OneSequenceGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                ),
              },
            ),
          ),

          // Top-left Live Activity Tag
          Positioned(
            top: 10,
            left: 10,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: isCritical
                      ? BrutalColors.dangerRed
                      : BrutalColors.pureBlack,
                  border: Border.all(
                    color: isCritical
                        ? BrutalColors.pureBlack
                        : BrutalColors.accentMint,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '● ${_activity.label}',
                  style: BrutalTypography.mono(
                    9,
                    color: isCritical
                        ? BrutalColors.starkWhite
                        : BrutalColors.accentMint,
                  ),
                ),
              ),
            ),
          ),

          // Top-right Biological Day Badge
          Positioned(
            top: 10,
            right: 10,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: BrutalColors.accentYellow,
                  border: Border.all(color: BrutalColors.pureBlack, width: 2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'DAY ${widget.cat.ageDays} · ${widget.cat.lifeStageLabel.split(' ').first}',
                  style: BrutalTypography.mono(9, color: BrutalColors.pureBlack),
                ),
              ),
            ),
          ),

          // Room Switcher Pills (FOLLOW | BED | LIVING | KITCHEN)
          Positioned(
            bottom: 44,
            left: 10,
            right: 10,
            child: Row(
              children: const [
                MapEntry('follow', 'FOLLOW'),
                MapEntry('bedroom', 'BEDROOM'),
                MapEntry('living', 'LIVING'),
                MapEntry('kitchen', 'KITCHEN'),
              ].map((entry) {
                final sel = _cameraRoom == entry.key;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: entry.key == 'kitchen' ? 0 : 4,
                    ),
                    child: GestureDetector(
                      onTap: () => _selectRoom(entry.key),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        decoration: BoxDecoration(
                          color: sel
                              ? BrutalColors.accentYellow
                              : const Color(0xCC121212),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: sel
                                ? BrutalColors.pureBlack
                                : BrutalColors.starkWhite,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          entry.value,
                          style: BrutalTypography.mono(
                            8,
                            color: sel
                                ? BrutalColors.pureBlack
                                : BrutalColors.starkWhite,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Bottom interactive controls (Orbit vs Pet mode + Pet CTA)
          Positioned(
            bottom: 10,
            left: 10,
            right: 10,
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() => _petMode = !_petMode);
                    _pushStateToWebGL();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _petMode
                          ? BrutalColors.accentMint
                          : const Color(0xDD121212),
                      border: Border.all(
                        color: _petMode
                            ? BrutalColors.pureBlack
                            : BrutalColors.starkWhite,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _petMode ? 'MODE: RUB TO PET' : 'MODE: 3D ORBIT',
                      style: BrutalTypography.mono(
                        9,
                        color: _petMode
                            ? BrutalColors.pureBlack
                            : BrutalColors.starkWhite,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _petButtonTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: BrutalColors.accentYellow,
                      border: Border.all(
                        color: BrutalColors.pureBlack,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '♥ PET ${widget.cat.name.toUpperCase()}',
                      style: BrutalTypography.mono(
                        9,
                        color: BrutalColors.pureBlack,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
