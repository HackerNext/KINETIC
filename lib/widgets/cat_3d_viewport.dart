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
    this.height = 340,
    this.compact = false,
  });

  @override
  State<Cat3DViewport> createState() => _Cat3DViewportState();
}

class _Cat3DViewportState extends State<Cat3DViewport> {
  late final WebViewController _webController;
  Timer? _behaviorTimer;
  final math.Random _rng = math.Random();

  CatActivity _activity = CatActivity.idle;
  bool _petMode = false;
  bool _pageLoaded = false;

  @override
  void initState() {
    super.initState();
    _pickNextBehavior(notify: false);

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF181512))
      ..addJavaScriptChannel(
        'KineticCatChannel',
        onMessageReceived: (msg) {
          if (msg.message == 'pet') {
            HapticFeedback.lightImpact();
            if (mounted &&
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

    _behaviorTimer = Timer.periodic(
      const Duration(seconds: 7),
      (_) => _pickNextBehavior(notify: true),
    );
  }

  @override
  void didUpdateWidget(covariant Cat3DViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cat.weaknessStage == CatWeaknessStage.criticalWeakest ||
        widget.cat.weaknessStage == CatWeaknessStage.weak) {
      _activity = CatActivity.weak;
    }
    _pushStateToWebGL();
  }

  @override
  void dispose() {
    _behaviorTimer?.cancel();
    super.dispose();
  }

  String _colorHex(Color c) {
    final argb = c.toARGB32();
    final rgb = argb & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  void _pickNextBehavior({required bool notify}) {
    final weakness = widget.cat.weaknessStage;
    CatActivity chosen;

    if (weakness == CatWeaknessStage.criticalWeakest ||
        weakness == CatWeaknessStage.weak) {
      chosen = CatActivity.weak;
    } else if (widget.cat.ageDays <= 10) {
      chosen = _rng.nextDouble() < 0.78
          ? CatActivity.sleeping
          : CatActivity.idle;
    } else {
      final weights = <CatActivity, double>{
        CatActivity.idle: 2.0,
        CatActivity.sleeping: 2.2,
        CatActivity.grooming: 1.5,
        CatActivity.zoomies: 1.2,
        if (widget.ownedToys.isNotEmpty) CatActivity.playing: 2.6,
        if (widget.cat.hunger < 65) CatActivity.eating: 1.8,
        if (widget.cat.hydration < 65) CatActivity.drinking: 1.8,
      };
      switch (widget.cat.personality) {
        case CatPersonality.sleepyhead:
          weights[CatActivity.sleeping] =
              (weights[CatActivity.sleeping] ?? 1) + 2.5;
          break;
        case CatPersonality.zoomieGoblin:
          weights[CatActivity.zoomies] =
              (weights[CatActivity.zoomies] ?? 1) + 2.8;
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
          weights[CatActivity.idle] = (weights[CatActivity.idle] ?? 1) + 1.8;
          break;
        case CatPersonality.cuddly:
          weights[CatActivity.grooming] =
              (weights[CatActivity.grooming] ?? 1) + 1.5;
          break;
      }

      final totalW = weights.values.fold<double>(0, (a, b) => a + b);
      double r = _rng.nextDouble() * totalW;
      chosen = CatActivity.idle;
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
    if (!_pageLoaded) return;
    final payload = {
      'name': widget.cat.name,
      'breed': widget.cat.breed.name,
      'coat': widget.cat.coat.name,
      'baseHex': _colorHex(widget.cat.coat.baseColor),
      'accentHex': _colorHex(widget.cat.coat.accentColor),
      'bellyHex': _colorHex(widget.cat.coat.bellyColor),
      'leftEyeHex': _colorHex(widget.cat.eyeType.leftEyeColor),
      'rightEyeHex': _colorHex(widget.cat.eyeType.rightEyeColor),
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
    };
    final encoded = jsonEncode(jsonEncode(payload));
    _webController.runJavaScript('window.updateCatState($encoded);');
  }

  void _petButtonTap() {
    HapticFeedback.lightImpact();
    if (_pageLoaded) {
      _webController.runJavaScript('window.triggerPetFromFlutter();');
    }
    setState(() {
      _activity = widget.cat.weaknessStage == CatWeaknessStage.criticalWeakest
          ? CatActivity.weak
          : CatActivity.purring;
    });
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
        color: const Color(0xFF181512),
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
          // Real GPU-Accelerated WebGL 3D Engine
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
                          : BrutalColors.surfaceCharcoal,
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
