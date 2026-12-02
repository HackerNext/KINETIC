import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    this.height = 310,
    this.compact = false,
  });

  @override
  State<Cat3DViewport> createState() => _Cat3DViewportState();
}

class _Cat3DViewportState extends State<Cat3DViewport>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop;
  Timer? _behaviorTimer;
  final math.Random _rng = math.Random();

  // 3D Camera Orbit Angles
  double _yaw = 0.42;
  double _pitch = 0.36;

  // Autonomous Cat State in 3D Room
  CatActivity _activity = CatActivity.idle;
  double _catX = 0.0;
  double _catZ = 0.0;
  double _catFacing = 0.0;
  double _targetX = 0.0;
  double _targetZ = 0.0;

  // Interactive petting state
  bool _isPetting = false;
  double _petEnergy = 0.0;
  double _lastPetNotifySec = -10.0;
  final List<_FloatingParticle> _particles = [];
  double _elapsedSec = 0.0;
  double _lastFrameSec = 0.0;

  // Interaction mode: false = Orbit/Tap-to-Pet, true = Dedicated Rub-to-Pet
  bool _petMode = false;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..addListener(_onFrame);
    _loop.repeat();

    _pickNextBehavior();
    _behaviorTimer = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _pickNextBehavior(),
    );
  }

  @override
  void didUpdateWidget(covariant Cat3DViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cat.id != widget.cat.id) {
      _catX = 0;
      _catZ = 0;
      _pickNextBehavior();
    }
    if (widget.cat.weaknessStage == CatWeaknessStage.criticalWeakest ||
        widget.cat.weaknessStage == CatWeaknessStage.weak) {
      _activity = CatActivity.weak;
    }
  }

  @override
  void dispose() {
    _behaviorTimer?.cancel();
    _loop.dispose();
    super.dispose();
  }

  void _pickNextBehavior() {
    if (_isPetting) return;
    final weakness = widget.cat.weaknessStage;
    if (weakness == CatWeaknessStage.criticalWeakest ||
        weakness == CatWeaknessStage.weak) {
      setState(() {
        _activity = CatActivity.weak;
        _targetX = 0;
        _targetZ = 0;
      });
      return;
    }

    // Newborn kittens (Day 1-10) mostly sleep/curl gently
    if (widget.cat.ageDays <= 10) {
      setState(() {
        _activity = _rng.nextDouble() < 0.78
            ? CatActivity.sleeping
            : CatActivity.idle;
        _targetX = 0;
        _targetZ = 0;
      });
      return;
    }

    final weights = <CatActivity, double>{
      CatActivity.idle: 2.0,
      CatActivity.sleeping: 2.2,
      CatActivity.grooming: 1.6,
      CatActivity.zoomies: 1.2,
      if (widget.ownedToys.isNotEmpty) CatActivity.playing: 2.6,
      if (widget.cat.hunger < 65) CatActivity.eating: 1.8,
      if (widget.cat.hydration < 65) CatActivity.drinking: 1.8,
    };

    // Personality bias
    switch (widget.cat.personality) {
      case CatPersonality.sleepyhead:
        weights[CatActivity.sleeping] = (weights[CatActivity.sleeping] ?? 1) + 2.5;
        break;
      case CatPersonality.zoomieGoblin:
        weights[CatActivity.zoomies] = (weights[CatActivity.zoomies] ?? 1) + 2.8;
        break;
      case CatPersonality.playful:
        if (widget.ownedToys.isNotEmpty) {
          weights[CatActivity.playing] = (weights[CatActivity.playing] ?? 1) + 2.8;
        } else {
          weights[CatActivity.zoomies] = (weights[CatActivity.zoomies] ?? 1) + 1.5;
        }
        break;
      case CatPersonality.curious:
        weights[CatActivity.idle] = (weights[CatActivity.idle] ?? 1) + 1.8;
        break;
      case CatPersonality.cuddly:
        weights[CatActivity.grooming] = (weights[CatActivity.grooming] ?? 1) + 1.5;
        break;
    }

    final totalW = weights.values.fold<double>(0, (a, b) => a + b);
    double r = _rng.nextDouble() * totalW;
    CatActivity chosen = CatActivity.idle;
    for (final entry in weights.entries) {
      r -= entry.value;
      if (r <= 0) {
        chosen = entry.key;
        break;
      }
    }

    setState(() {
      _activity = chosen;
      if (chosen == CatActivity.sleeping && widget.ownedBeds.isNotEmpty) {
        _targetX = -1.15;
        _targetZ = -0.85;
      } else if (chosen == CatActivity.eating) {
        _targetX = 1.05;
        _targetZ = -0.70;
      } else if (chosen == CatActivity.drinking) {
        _targetX = 1.25;
        _targetZ = 0.05;
      } else if (chosen == CatActivity.playing) {
        _targetX = 0.55;
        _targetZ = 0.85;
      } else {
        _targetX = (_rng.nextDouble() - 0.5) * 1.4;
        _targetZ = (_rng.nextDouble() - 0.5) * 1.2;
      }
    });
  }

  void _onFrame() {
    final nowSec = _loop.value * 60.0;
    double dt = nowSec - _lastFrameSec;
    if (dt < 0 || dt > 0.2) dt = 0.016;
    _lastFrameSec = nowSec;
    _elapsedSec += dt;

    // Move cat smoothly in 3D room according to current activity
    if (_activity == CatActivity.zoomies) {
      final t = _elapsedSec * 3.1;
      final nx = math.sin(t) * 1.25;
      final nz = math.sin(t * 2.0) * 0.75;
      _catFacing = math.atan2(nx - _catX, nz - _catZ);
      _catX = nx;
      _catZ = nz;
      if (_rng.nextDouble() < 0.14) {
        _particles.add(_FloatingParticle(
          x: _catX,
          y: 0.12,
          z: _catZ,
          text: '⚡',
          color: BrutalColors.accentYellow,
          life: 0.7,
        ));
      }
    } else if (_activity == CatActivity.playing && widget.ownedToys.isNotEmpty) {
      final t = _elapsedSec * 1.9;
      final nx = 0.45 + math.cos(t) * 0.42;
      final nz = 0.70 + math.sin(t) * 0.35;
      _catFacing = math.atan2(nx - _catX, nz - _catZ);
      _catX += (nx - _catX) * (dt * 4.0).clamp(0.0, 1.0);
      _catZ += (nz - _catZ) * (dt * 4.0).clamp(0.0, 1.0);
    } else if (!_isPetting) {
      final dx = _targetX - _catX;
      final dz = _targetZ - _catZ;
      final dist = math.sqrt(dx * dx + dz * dz);
      if (dist > 0.04) {
        final speed = _activity == CatActivity.weak ? 0.35 : 0.95;
        final step = math.min(dist, speed * dt);
        _catX += (dx / dist) * step;
        _catZ += (dz / dist) * step;
        _catFacing = math.atan2(dx, dz);
      }
    }

    // Decay pet energy
    if (!_isPetting && _petEnergy > 0) {
      _petEnergy = (_petEnergy - dt * 1.4).clamp(0.0, 1.0);
    }

    // Sleeping Zzz particles
    if (_activity == CatActivity.sleeping && _rng.nextDouble() < 0.025) {
      _particles.add(_FloatingParticle(
        x: _catX,
        y: 0.85,
        z: _catZ,
        text: 'Z',
        color: BrutalColors.mutedGray,
        life: 1.4,
      ));
    }

    // Update floating particles
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.y += dt * 0.65;
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
      }
    }
  }

  void _triggerPetBurst() {
    HapticFeedback.lightImpact();
    _petEnergy = 1.0;
    _isPetting = true;
    _activity = widget.cat.weaknessStage == CatWeaknessStage.criticalWeakest
        ? CatActivity.weak
        : CatActivity.purring;

    _particles.add(_FloatingParticle(
      x: _catX + (_rng.nextDouble() - 0.5) * 0.35,
      y: 0.95,
      z: _catZ + (_rng.nextDouble() - 0.5) * 0.35,
      text: widget.cat.weaknessStage == CatWeaknessStage.criticalWeakest
          ? '♥'
          : (_rng.nextBool() ? '♥' : 'PURR'),
      color: widget.cat.weaknessStage == CatWeaknessStage.criticalWeakest
          ? BrutalColors.dangerRed
          : BrutalColors.accentMint,
      life: 1.15,
    ));

    if (_elapsedSec - _lastPetNotifySec > 2.2) {
      _lastPetNotifySec = _elapsedSec;
      widget.onPetted?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final weakness = widget.cat.weaknessStage;
    final isCritical = weakness == CatWeaknessStage.criticalWeakest;

    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: BrutalColors.bgPitch,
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
          // 3D Interactive Canvas
          Positioned.fill(
            child: GestureDetector(
              onTap: _triggerPetBurst,
              onDoubleTap: () => setState(() {
                _yaw = 0.42;
                _pitch = 0.36;
              }),
              onPanUpdate: (details) {
                if (_petMode) {
                  if (_rng.nextDouble() < 0.25) {
                    _triggerPetBurst();
                  }
                } else {
                  setState(() {
                    _yaw += details.delta.dx * 0.012;
                    _pitch = (_pitch + details.delta.dy * 0.008).clamp(0.14, 0.98);
                  });
                }
              },
              onPanEnd: (_) {
                if (_isPetting) {
                  Future.delayed(const Duration(milliseconds: 900), () {
                    if (mounted) {
                      setState(() => _isPetting = false);
                    }
                  });
                }
              },
              child: AnimatedBuilder(
                animation: _loop,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _Cat3DPainter(
                      cat: widget.cat,
                      activity: _activity,
                      yaw: _yaw,
                      pitch: _pitch,
                      time: _elapsedSec,
                      catX: _catX,
                      catZ: _catZ,
                      catFacing: _catFacing,
                      petEnergy: _petEnergy,
                      ownedToys: widget.ownedToys,
                      ownedBeds: widget.ownedBeds,
                      particles: _particles,
                    ),
                  );
                },
              ),
            ),
          ),

          // Top-left Live Activity & Age Tag
          Positioned(
            top: 10,
            left: 10,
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

          // Top-right Biological Day Badge
          Positioned(
            top: 10,
            right: 10,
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

          // Bottom interactive controls (Orbit vs Pet mode)
          if (!widget.compact)
            Positioned(
              bottom: 10,
              left: 10,
              right: 10,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _petMode = !_petMode),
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
                        _petMode ? 'MODE: RUB TO PET' : 'MODE: DRAG 3D ORBIT',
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
                    onTap: _triggerPetBurst,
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

class _FloatingParticle {
  double x;
  double y;
  double z;
  final String text;
  final Color color;
  double life;

  _FloatingParticle({
    required this.x,
    required this.y,
    required this.z,
    required this.text,
    required this.color,
    required this.life,
  });
}

class _Vec3 {
  final double x;
  final double y;
  final double z;

  const _Vec3(this.x, this.y, this.z);

  _Vec3 operator +(_Vec3 o) => _Vec3(x + o.x, y + o.y, z + o.z);
  _Vec3 operator -(_Vec3 o) => _Vec3(x - o.x, y - o.y, z - o.z);
  _Vec3 operator *(double s) => _Vec3(x * s, y * s, z * s);

  _Vec3 rotateY(double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return _Vec3(x * c + z * s, y, -x * s + z * c);
  }

  _Vec3 rotateX(double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return _Vec3(x, y * c - z * s, y * s + z * c);
  }
}

class _Projected {
  final Offset screen;
  final double depth;
  final double scale;

  const _Projected(this.screen, this.depth, this.scale);
}

class _RenderPrimitive {
  final double depth;
  final void Function(Canvas canvas) draw;

  const _RenderPrimitive(this.depth, this.draw);
}

class _Cat3DPainter extends CustomPainter {
  final CatProfile cat;
  final CatActivity activity;
  final double yaw;
  final double pitch;
  final double time;
  final double catX;
  final double catZ;
  final double catFacing;
  final double petEnergy;
  final List<String> ownedToys;
  final List<String> ownedBeds;
  final List<_FloatingParticle> particles;

  _Cat3DPainter({
    required this.cat,
    required this.activity,
    required this.yaw,
    required this.pitch,
    required this.time,
    required this.catX,
    required this.catZ,
    required this.catFacing,
    required this.petEnergy,
    required this.ownedToys,
    required this.ownedBeds,
    required this.particles,
  });

  _Projected _project(_Vec3 world, Size size) {
    // Camera orbit transform around room center (0, 0.35, 0)
    final shifted = _Vec3(world.x, world.y - 0.35, world.z);
    final cam = shifted.rotateY(yaw).rotateX(pitch);
    const double camDist = 5.2;
    final double z = (cam.z + camDist).clamp(0.8, 30.0);
    final double focal = math.min(size.width, size.height) * 1.15;
    final double s = focal / z;
    final double sx = size.width * 0.5 + cam.x * s;
    final double sy = size.height * 0.55 - cam.y * s;
    return _Projected(Offset(sx, sy), z, s);
  }

  Color _shade(Color base, double lightFactor) {
    // Dull coat slightly if weakening
    Color c = base;
    if (cat.weaknessStage == CatWeaknessStage.criticalWeakest) {
      c = Color.lerp(base, const Color(0xFF5A5252), 0.35)!;
    } else if (cat.weaknessStage == CatWeaknessStage.weak) {
      c = Color.lerp(base, const Color(0xFF6A6565), 0.18)!;
    }
    if (lightFactor >= 1.0) {
      return Color.lerp(c, Colors.white, ((lightFactor - 1.0) * 0.45).clamp(0.0, 0.45))!;
    }
    return Color.lerp(c, Colors.black, ((1.0 - lightFactor) * 0.55).clamp(0.0, 0.55))!;
  }

  void _add3DSphere(
    List<_RenderPrimitive> queue,
    Size size,
    _Vec3 center,
    double rx,
    double ry,
    Color baseColor, {
    bool outline = true,
    double outlineWidth = 1.6,
  }) {
    final p = _project(center, size);
    final w = rx * p.scale;
    final h = ry * p.scale;
    if (w < 0.8 || h < 0.8) return;

    queue.add(_RenderPrimitive(p.depth, (canvas) {
      final rect = Rect.fromCenter(center: p.screen, width: w * 2, height: h * 2);
      // 3D directional shading gradient (top-left key light)
      final grad = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 0.95,
        colors: [
          _shade(baseColor, 1.32),
          _shade(baseColor, 1.0),
          _shade(baseColor, 0.58),
        ],
        stops: const [0.0, 0.55, 1.0],
      );
      final fillPaint = Paint()..shader = grad.createShader(rect);
      canvas.drawOval(rect, fillPaint);

      if (outline) {
        final stroke = Paint()
          ..color = const Color(0xCC000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineWidth;
        canvas.drawOval(rect, stroke);
      }
    }));
  }

  void _add3DPoly(
    List<_RenderPrimitive> queue,
    Size size,
    List<_Vec3> pts,
    Color color, {
    bool outline = true,
  }) {
    final proj = pts.map((pt) => _project(pt, size)).toList();
    final avgDepth =
        proj.fold<double>(0, (sum, p) => sum + p.depth) / proj.length;

    queue.add(_RenderPrimitive(avgDepth, (canvas) {
      final path = Path()..moveTo(proj.first.screen.dx, proj.first.screen.dy);
      for (int i = 1; i < proj.length; i++) {
        path.lineTo(proj[i].screen.dx, proj[i].screen.dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color);
      if (outline) {
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xCC000000)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }));
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw 3D Room Floor Plane & Perspective Grid
    _drawRoomFloor(canvas, size);

    final queue = <_RenderPrimitive>[];

    // 2. Draw 3D Food & Water Bowls in corner of room
    _add3DBowl(queue, size, const _Vec3(1.25, 0.0, -0.78),
        fillColor: cat.hunger > 15 ? const Color(0xFF9C5B3B) : const Color(0xFF262626),
        rimColor: BrutalColors.accentYellow);
    _add3DBowl(queue, size, const _Vec3(1.42, 0.0, -0.05),
        fillColor: cat.hydration > 15 ? const Color(0xFF38BDF8) : const Color(0xFF262626),
        rimColor: BrutalColors.accentMint);

    // 3. Draw 3D Bed if owned
    if (ownedBeds.isNotEmpty) {
      _add3DBed(queue, size, const _Vec3(-1.20, 0.0, -0.88), ownedBeds.last);
    }

    // 4. Draw 3D Toys if owned
    if (ownedToys.contains('toy_yarn')) {
      final roll = activity == CatActivity.playing ? math.sin(time * 4.5) * 0.25 : 0.0;
      _add3DSphere(
        queue,
        size,
        _Vec3(0.75 + roll, 0.14, 0.85),
        0.14,
        0.14,
        const Color(0xFFEF4444),
      );
    }
    if (ownedToys.contains('toy_mouse')) {
      final scoot = activity == CatActivity.playing ? math.cos(time * 3.8) * 0.22 : 0.0;
      _add3DSphere(
        queue,
        size,
        _Vec3(-0.35 + scoot, 0.09, 0.95),
        0.14,
        0.09,
        const Color(0xFFB4B4BC),
      );
    }
    if (ownedToys.contains('toy_laser')) {
      final lx = math.sin(time * 3.4) * 1.1;
      final lz = math.cos(time * 2.7) * 0.9;
      final lp = _project(_Vec3(lx, 0.02, lz), size);
      queue.add(_RenderPrimitive(lp.depth, (c) {
        c.drawCircle(lp.screen, 5.5, Paint()..color = const Color(0x55EF4444));
        c.drawCircle(lp.screen, 2.8, Paint()..color = const Color(0xFFFF2E2E));
      }));
    }

    // 5. Draw Articulated 3D Cat!
    _add3DCat(queue, size);

    // 6. Floating 3D Particles (Purrs, Hearts, Zzz, Zoomie sparks)
    for (final pt in particles) {
      final p = _project(_Vec3(pt.x, pt.y, pt.z), size);
      queue.add(_RenderPrimitive(p.depth - 0.5, (c) {
        final tp = TextPainter(
          text: TextSpan(
            text: pt.text,
            style: TextStyle(
              color: pt.color.withAlpha(((pt.life.clamp(0.0, 1.0) * 255).round().clamp(0, 255))),
              fontSize: 13,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(c, p.screen - Offset(tp.width / 2, tp.height / 2));
      }));
    }

    // Painter's Algorithm: Back-to-front Z-depth sort
    queue.sort((a, b) => b.depth.compareTo(a.depth));
    for (final item in queue) {
      item.draw(canvas);
    }
  }

  void _drawRoomFloor(Canvas canvas, Size size) {
    final floorCorners = [
      const _Vec3(-1.85, 0, -1.65),
      const _Vec3(1.85, 0, -1.65),
      const _Vec3(1.85, 0, 1.65),
      const _Vec3(-1.85, 0, 1.65),
    ].map((v) => _project(v, size).screen).toList();

    final floorPath = Path()..addPolygon(floorCorners, true);
    canvas.drawPath(floorPath, Paint()..color = const Color(0xFF161616));
    canvas.drawPath(
      floorPath,
      Paint()
        ..color = const Color(0xFF333333)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Perspective Grid Lines
    final gridPaint = Paint()
      ..color = const Color(0xFF232323)
      ..strokeWidth = 1.0;
    for (double i = -1.5; i <= 1.5; i += 0.5) {
      final a = _project(_Vec3(i, 0, -1.65), size).screen;
      final b = _project(_Vec3(i, 0, 1.65), size).screen;
      canvas.drawLine(a, b, gridPaint);
      final c = _project(_Vec3(-1.85, 0, i), size).screen;
      final d = _project(_Vec3(1.85, 0, i), size).screen;
      canvas.drawLine(c, d, gridPaint);
    }

    // Critical Weakest Stage Floor Alert Pulse
    if (cat.weaknessStage == CatWeaknessStage.criticalWeakest) {
      final pulse = 0.5 + 0.5 * math.sin(time * 5.0);
      final center = _project(_Vec3(catX, 0.01, catZ), size);
      canvas.drawOval(
        Rect.fromCenter(
          center: center.screen,
          width: 96 + pulse * 18,
          height: 44 + pulse * 8,
        ),
        Paint()
          ..color = BrutalColors.dangerRed.withAlpha(((0.25 + pulse * 0.35) * 255).round().clamp(0, 255))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  void _add3DBowl(
    List<_RenderPrimitive> queue,
    Size size,
    _Vec3 pos, {
    required Color fillColor,
    required Color rimColor,
  }) {
    _add3DSphere(queue, size, _Vec3(pos.x, 0.06, pos.z), 0.22, 0.09, rimColor);
    _add3DSphere(queue, size, _Vec3(pos.x, 0.095, pos.z), 0.16, 0.055, fillColor,
        outline: false);
  }

  void _add3DBed(
    List<_RenderPrimitive> queue,
    Size size,
    _Vec3 pos,
    String bedId,
  ) {
    if (bedId == 'bed_box') {
      // 3D Cardboard Box
      final boxColor = const Color(0xFFB88958);
      final darkBox = const Color(0xFF8C6239);
      _add3DPoly(
        queue,
        size,
        [
          pos + const _Vec3(-0.42, 0.0, -0.35),
          pos + const _Vec3(0.42, 0.0, -0.35),
          pos + const _Vec3(0.42, 0.24, -0.35),
          pos + const _Vec3(-0.42, 0.24, -0.35),
        ],
        darkBox,
      );
      _add3DPoly(
        queue,
        size,
        [
          pos + const _Vec3(-0.42, 0.0, 0.35),
          pos + const _Vec3(0.42, 0.0, 0.35),
          pos + const _Vec3(0.42, 0.22, 0.35),
          pos + const _Vec3(-0.42, 0.22, 0.35),
        ],
        boxColor,
      );
    } else if (bedId == 'bed_tree') {
      // Deluxe Cat Condo Base + Pillar + Perch
      _add3DSphere(queue, size, pos + const _Vec3(0, 0.08, 0), 0.50, 0.12,
          const Color(0xFF3A3A44));
      _add3DSphere(queue, size, pos + const _Vec3(-0.22, 0.42, -0.18), 0.11,
          0.34, const Color(0xFFC7A479));
      _add3DSphere(queue, size, pos + const _Vec3(-0.22, 0.76, -0.18), 0.36,
          0.10, BrutalColors.accentYellow);
    } else {
      // Plush Donut Bed
      _add3DSphere(queue, size, pos + const _Vec3(0, 0.10, 0), 0.50, 0.18,
          const Color(0xFF474E5D));
      _add3DSphere(queue, size, pos + const _Vec3(0, 0.14, 0), 0.34, 0.10,
          const Color(0xFF2B303A),
          outline: false);
    }
  }

  void _add3DCat(List<_RenderPrimitive> queue, Size size) {
    final growth = cat.biologicalGrowthScale * cat.breed.adultSizeMultiplier;
    final fluff = cat.breed.fluffFactor;
    final coat = cat.coat;
    final baseCol = coat.baseColor;
    final accCol = coat.accentColor;
    final bellyCol = coat.bellyColor;

    final bool isSleeping = activity == CatActivity.sleeping;
    final bool isWeak = activity == CatActivity.weak;
    final bool isZoomies = activity == CatActivity.zoomies;
    final bool isGrooming = activity == CatActivity.grooming;
    final bool isEatingOrDrinking =
        activity == CatActivity.eating || activity == CatActivity.drinking;

    final breathe = math.sin(time * (isWeak ? 1.6 : 2.8)) * 0.025 * growth;
    final shiver = (cat.weaknessStage == CatWeaknessStage.criticalWeakest)
        ? math.sin(time * 24.0) * 0.015
        : 0.0;
    final bounce = isZoomies
        ? (math.sin(time * 14.0).abs() * 0.16 * growth)
        : (activity == CatActivity.playing
            ? math.sin(time * 7.0).abs() * 0.08 * growth
            : 0.0);

    // Helper: transform cat-local 3D coordinates into world space
    _Vec3 toWorld(double lx, double ly, double lz) {
      final v = _Vec3(lx * growth, ly * growth + bounce, lz * growth)
          .rotateY(catFacing);
      return _Vec3(catX + shiver + v.x, v.y, catZ + v.z);
    }

    // Soft dark ground contact shadow under cat
    final shadowPos = _project(_Vec3(catX, 0.01, catZ), size);
    queue.add(_RenderPrimitive(shadowPos.depth + 0.5, (c) {
      final rx = 0.52 * growth * shadowPos.scale;
      final ry = 0.24 * growth * shadowPos.scale;
      c.drawOval(
        Rect.fromCenter(center: shadowPos.screen, width: rx * 2, height: ry * 2),
        Paint()..color = const Color(0x88000000),
      );
    }));

    // Posture offsets
    final double bodyY = (isSleeping || isWeak) ? 0.22 : 0.42;
    final double headY = isSleeping
        ? 0.26
        : (isWeak
            ? 0.24
            : (isEatingOrDrinking ? 0.26 : 0.66 + petEnergy * 0.05));
    final double headZ = isSleeping ? 0.32 : (isWeak ? 0.44 : 0.44);

    // 1. Torso / Spine (2 overlapping shaded 3D spheres for organic feline silhouette)
    _add3DSphere(
      queue,
      size,
      toWorld(0, bodyY + breathe, -0.14),
      0.30 * fluff * growth,
      0.26 * fluff * growth,
      baseCol,
    );
    _add3DSphere(
      queue,
      size,
      toWorld(0, bodyY + 0.03 + breathe, 0.16),
      0.27 * fluff * growth,
      0.25 * fluff * growth,
      baseCol,
    );

    // Belly / Tuxedo Chest Patch
    if (coat.isTuxedo || coat.isCalico || coat == NaturalCoat.gingerTabby) {
      _add3DSphere(
        queue,
        size,
        toWorld(0, bodyY - 0.04, 0.26),
        0.16 * growth,
        0.15 * growth,
        bellyCol,
        outline: false,
      );
    }

    // Coat Markings (Tabby Stripes / Bengal Rosettes / Calico Patches)
    if (coat.isTabby) {
      for (final zOff in [-0.22, -0.06, 0.10]) {
        _add3DSphere(
          queue,
          size,
          toWorld(0, bodyY + 0.18 + breathe, zOff),
          0.17 * growth,
          0.05 * growth,
          accCol,
          outline: false,
        );
      }
    } else if (coat.isSpotted) {
      final spots = [
        [-0.18, 0.06, -0.16],
        [0.18, 0.08, -0.05],
        [-0.16, 0.10, 0.10],
        [0.16, 0.04, -0.22],
      ];
      for (final sp in spots) {
        _add3DSphere(
          queue,
          size,
          toWorld(sp[0], bodyY + sp[1], sp[2]),
          0.07 * growth,
          0.06 * growth,
          accCol,
          outline: false,
        );
      }
    } else if (coat.isCalico) {
      _add3DSphere(queue, size, toWorld(-0.18, bodyY + 0.08, -0.10),
          0.13 * growth, 0.11 * growth, const Color(0xFFD2722B),
          outline: false);
      _add3DSphere(queue, size, toWorld(0.17, bodyY + 0.06, 0.04),
          0.12 * growth, 0.10 * growth, const Color(0xFF232529),
          outline: false);
    }

    // Equipped 3D Clothes on Body!
    final cloth = cat.equippedClothingId;
    if (cloth == 'cloth_sweater') {
      _add3DSphere(
        queue,
        size,
        toWorld(0, bodyY + 0.02 + breathe, 0.03),
        0.29 * fluff * growth,
        0.26 * fluff * growth,
        BrutalColors.accentMint,
      );
    } else if (cloth == 'cloth_cape') {
      _add3DPoly(
        queue,
        size,
        [
          toWorld(-0.18, bodyY + 0.22, 0.24),
          toWorld(0.18, bodyY + 0.22, 0.24),
          toWorld(0.28, bodyY + 0.10, -0.44),
          toWorld(-0.28, bodyY + 0.10, -0.44),
        ],
        const Color(0xFFDC2626),
      );
    }

    // 2. Articulated 3D Legs & Paws
    if (!isSleeping && !isWeak) {
      final stride = (isZoomies || activity == CatActivity.playing)
          ? math.sin(time * (isZoomies ? 16.0 : 8.0)) * 0.16
          : 0.0;
      final pawColor = coat.isTuxedo
          ? Colors.white
          : (coat.isPointed ? accCol : baseCol);
      final legPositions = [
        [-0.16, 0.16, 0.24 + stride], // Front Left
        [
          0.16,
          isGrooming ? 0.42 + math.sin(time * 7.0) * 0.08 : 0.16,
          isGrooming ? 0.42 : 0.24 - stride
        ], // Front Right (lifts when grooming!)
        [-0.18, 0.15, -0.24 - stride], // Back Left
        [0.18, 0.15, -0.24 + stride], // Back Right
      ];
      for (final lp in legPositions) {
        _add3DSphere(
          queue,
          size,
          toWorld(lp[0], lp[1], lp[2]),
          0.085 * growth,
          0.15 * growth,
          pawColor,
        );
      }
    } else {
      // Tucked sleeping/weak paws
      final pawColor = coat.isTuxedo ? Colors.white : baseCol;
      _add3DSphere(queue, size, toWorld(-0.15, 0.08, 0.34), 0.09 * growth,
          0.07 * growth, pawColor);
      _add3DSphere(queue, size, toWorld(0.15, 0.08, 0.34), 0.09 * growth,
          0.07 * growth, pawColor);
    }

    // 3. Articulated Multi-Segment 3D Tail
    final tailWag = isWeak
        ? 0.03
        : math.sin(time * (isZoomies ? 12.0 : 3.2)) * (isZoomies ? 0.28 : 0.16);
    final tailSegments = cat.ageDays <= 10 ? 3 : 5;
    final tailCol = coat.isPointed ? accCol : baseCol;
    for (int i = 0; i < tailSegments; i++) {
      final t = (i + 1) / tailSegments;
      final tx = tailWag * t * 1.3;
      final ty = (isSleeping || isWeak)
          ? 0.14 + t * 0.06
          : bodyY + 0.08 + math.sin(t * math.pi * 0.7) * (isZoomies ? 0.48 : 0.36);
      final tz = -0.36 - t * (isSleeping ? 0.15 : 0.42);
      final r = (0.075 - t * 0.018) * fluff * growth;
      _add3DSphere(queue, size, toWorld(tx, ty, tz), r, r, tailCol,
          outlineWidth: 1.2);
    }

    // 4. Neck Accessories (Bandana / Bow Tie)
    if (cloth == 'cloth_bandana') {
      _add3DPoly(
        queue,
        size,
        [
          toWorld(-0.18, headY - 0.18, headZ - 0.02),
          toWorld(0.18, headY - 0.18, headZ - 0.02),
          toWorld(0.0, headY - 0.38, headZ + 0.08),
        ],
        BrutalColors.accentYellow,
      );
    } else if (cloth == 'cloth_bowtie') {
      _add3DSphere(queue, size, toWorld(-0.07, headY - 0.21, headZ + 0.10),
          0.075 * growth, 0.05 * growth, BrutalColors.dangerRed);
      _add3DSphere(queue, size, toWorld(0.07, headY - 0.21, headZ + 0.10),
          0.075 * growth, 0.05 * growth, BrutalColors.dangerRed);
    }

    // 5. 3D Head & Breed-Specific Snout
    final headR = (cat.ageDays <= 21 ? 0.27 : 0.25) * fluff * growth;
    _add3DSphere(
      queue,
      size,
      toWorld(0, headY + breathe * 0.5, headZ),
      headR,
      headR * 0.92,
      baseCol,
    );

    // Siamese / Ragdoll dark face mask
    if (coat.isPointed) {
      _add3DSphere(
        queue,
        size,
        toWorld(0, headY - 0.03, headZ + 0.16),
        0.13 * growth,
        0.11 * growth,
        accCol,
        outline: false,
      );
    }

    // Snout / Muzzle
    final snoutProj = cat.breed.hasFlatSnout ? 0.16 : 0.21;
    _add3DSphere(
      queue,
      size,
      toWorld(0, headY - 0.06, headZ + snoutProj),
      0.10 * growth,
      0.075 * growth,
      coat.isPointed ? accCol : bellyCol,
      outline: false,
    );

    // 3D Nose
    _add3DSphere(
      queue,
      size,
      toWorld(0, headY - 0.035, headZ + snoutProj + 0.06),
      0.036 * growth,
      0.026 * growth,
      coat.noseColor,
      outline: false,
    );

    // 6. 3D Ears (Folded for Scottish Fold / Newborn, Tall + Lynx Tufts for Maine Coon)
    final earColor = coat.isPointed ? accCol : baseCol;
    final double earDroop = (cat.breed.hasFoldedEars || cat.ageDays <= 10 || isWeak)
        ? -0.09
        : 0.16;
    for (final side in [-1.0, 1.0]) {
      _add3DPoly(
        queue,
        size,
        [
          toWorld(side * 0.19, headY + 0.14, headZ - 0.02),
          toWorld(side * 0.06, headY + 0.20, headZ + 0.02),
          toWorld(side * 0.22, headY + 0.22 + earDroop, headZ + 0.04),
        ],
        earColor,
      );
      // Inner Pink Ear Triangle
      if (!cat.breed.hasFoldedEars && cat.ageDays > 10) {
        _add3DPoly(
          queue,
          size,
          [
            toWorld(side * 0.17, headY + 0.15, headZ + 0.01),
            toWorld(side * 0.09, headY + 0.19, headZ + 0.03),
            toWorld(side * 0.19, headY + 0.20 + earDroop * 0.72, headZ + 0.045),
          ],
          const Color(0xFFE5A4AC),
          outline: false,
        );
      }
      // Maine Coon Lynx Ear Tips
      if (cat.breed.hasLynxTufts && cat.ageDays > 21) {
        _add3DSphere(
          queue,
          size,
          toWorld(side * 0.22, headY + 0.39, headZ + 0.04),
          0.025 * growth,
          0.04 * growth,
          accCol,
          outline: false,
        );
      }
    }

    // 7. 3D Eyes (Biologically Accurate: Closed Days 1-10, Baby Blue Days 11-35, Genetic/Odd-Eyed Day 36+)
    final bool blinking = (time % 4.5) > 4.32;
    final bool eyesShut = cat.eyesClosedByBiology ||
        isSleeping ||
        blinking ||
        petEnergy > 0.35 ||
        cat.weaknessStage == CatWeaknessStage.criticalWeakest;

    final leftEyeCol = cat.hasBabyBlueEyesByBiology
        ? const Color(0xFF7DD3FC)
        : cat.eyeType.leftEyeColor;
    final rightEyeCol = cat.hasBabyBlueEyesByBiology
        ? const Color(0xFF7DD3FC)
        : cat.eyeType.rightEyeColor;

    final eyeY = headY + 0.03;
    final eyeZ = headZ + 0.20;

    for (final isLeft in [true, false]) {
      final side = isLeft ? -1.0 : 1.0;
      final ep = _project(toWorld(side * 0.095, eyeY, eyeZ), size);
      final eyeR = 0.052 * growth * ep.scale;
      final irisCol = isLeft ? leftEyeCol : rightEyeCol;

      queue.add(_RenderPrimitive(ep.depth - 0.03, (c) {
        if (eyesShut) {
          final lid = Paint()
            ..color = Colors.black
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round;
          final rect = Rect.fromCenter(
            center: ep.screen,
            width: eyeR * 2.0,
            height: eyeR * 1.1,
          );
          // Happy upward arc when purring, flat/droopy when sleeping/newborn/weak
          c.drawArc(
            rect,
            petEnergy > 0.35 ? math.pi : 0.1,
            petEnergy > 0.35 ? math.pi : math.pi - 0.2,
            false,
            lid,
          );
        } else {
          c.drawCircle(ep.screen, eyeR, Paint()..color = irisCol);
          c.drawCircle(
            ep.screen,
            eyeR,
            Paint()
              ..color = Colors.black
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          // Feline vertical slit pupil (wider when playful/zoomies!)
          final pupilW = (isZoomies || activity == CatActivity.playing)
              ? eyeR * 1.1
              : eyeR * 0.55;
          c.drawOval(
            Rect.fromCenter(
              center: ep.screen,
              width: pupilW,
              height: eyeR * 1.4,
            ),
            Paint()..color = Colors.black,
          );
          // Specular eye catchlight
          c.drawCircle(
            ep.screen + Offset(-eyeR * 0.32, -eyeR * 0.32),
            eyeR * 0.26,
            Paint()..color = Colors.white,
          );
        }
      }));
    }
  }

  @override
  bool shouldRepaint(covariant _Cat3DPainter oldDelegate) => true;
}
