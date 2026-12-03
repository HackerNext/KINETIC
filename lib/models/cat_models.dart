import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';

enum CatBreed {
  persian,
  britishShorthair,
  maineCoon,
  siamese,
  bengal,
  ragdoll,
  scottishFold,
  domesticShorthair,
}

extension CatBreedX on CatBreed {
  String get displayName {
    switch (this) {
      case CatBreed.persian:
        return 'Persian';
      case CatBreed.britishShorthair:
        return 'British Shorthair';
      case CatBreed.maineCoon:
        return 'Maine Coon';
      case CatBreed.siamese:
        return 'Siamese';
      case CatBreed.bengal:
        return 'Bengal';
      case CatBreed.ragdoll:
        return 'Ragdoll';
      case CatBreed.scottishFold:
        return 'Scottish Fold';
      case CatBreed.domesticShorthair:
        return 'Domestic Shorthair';
    }
  }

  String get tagline {
    switch (this) {
      case CatBreed.persian:
        return 'Long plush coat · calm & regal';
      case CatBreed.britishShorthair:
        return 'Dense teddy coat · steady & composed';
      case CatBreed.maineCoon:
        return 'Lynx ear tufts · giant gentle explorer';
      case CatBreed.siamese:
        return 'Sleek pointed coat · vocal & sharp';
      case CatBreed.bengal:
        return 'Wild leopard rosettes · athletic zoomies';
      case CatBreed.ragdoll:
        return 'Silky semi-long coat · affectionate & blue-eyed';
      case CatBreed.scottishFold:
        return 'Signature folded ears · owl-like & sweet';
      case CatBreed.domesticShorthair:
        return 'Classic resilient companion · versatile';
    }
  }

  double get fluffFactor {
    switch (this) {
      case CatBreed.persian:
        return 1.28;
      case CatBreed.maineCoon:
        return 1.22;
      case CatBreed.ragdoll:
        return 1.18;
      case CatBreed.britishShorthair:
      case CatBreed.scottishFold:
        return 1.12;
      case CatBreed.siamese:
      case CatBreed.bengal:
        return 0.92;
      case CatBreed.domesticShorthair:
        return 1.0;
    }
  }

  double get adultSizeMultiplier {
    switch (this) {
      case CatBreed.maineCoon:
        return 1.15;
      case CatBreed.ragdoll:
        return 1.08;
      case CatBreed.siamese:
        return 0.94;
      default:
        return 1.0;
    }
  }

  bool get hasFoldedEars => this == CatBreed.scottishFold;
  bool get hasLynxTufts => this == CatBreed.maineCoon;
  bool get hasFlatSnout => this == CatBreed.persian;

  List<NaturalCoat> get allowedCoats {
    switch (this) {
      case CatBreed.persian:
        return [
          NaturalCoat.snowWhite,
          NaturalCoat.cream,
          NaturalCoat.silverTabby,
          NaturalCoat.smokeGrey,
          NaturalCoat.gingerTabby,
          NaturalCoat.calico,
        ];
      case CatBreed.britishShorthair:
        return [
          NaturalCoat.blueGrey,
          NaturalCoat.cream,
          NaturalCoat.silverTabby,
          NaturalCoat.tuxedo,
          NaturalCoat.cinnamon,
        ];
      case CatBreed.maineCoon:
        return [
          NaturalCoat.brownTabby,
          NaturalCoat.silverTabby,
          NaturalCoat.gingerTabby,
          NaturalCoat.smokeGrey,
          NaturalCoat.tuxedo,
        ];
      case CatBreed.siamese:
        return [
          NaturalCoat.sealPoint,
          NaturalCoat.bluePoint,
          NaturalCoat.chocolatePoint,
        ];
      case CatBreed.bengal:
        return [
          NaturalCoat.goldenSpotted,
          NaturalCoat.silverSpotted,
          NaturalCoat.cinnamon,
        ];
      case CatBreed.ragdoll:
        return [
          NaturalCoat.sealPoint,
          NaturalCoat.bluePoint,
          NaturalCoat.snowWhite,
        ];
      case CatBreed.scottishFold:
        return [
          NaturalCoat.blueGrey,
          NaturalCoat.silverTabby,
          NaturalCoat.cream,
          NaturalCoat.gingerTabby,
          NaturalCoat.calico,
        ];
      case CatBreed.domesticShorthair:
        return [
          NaturalCoat.gingerTabby,
          NaturalCoat.tuxedo,
          NaturalCoat.brownTabby,
          NaturalCoat.solidBlack,
          NaturalCoat.calico,
          NaturalCoat.snowWhite,
          NaturalCoat.silverTabby,
        ];
    }
  }
}

enum NaturalCoat {
  gingerTabby,
  brownTabby,
  silverTabby,
  tuxedo,
  solidBlack,
  snowWhite,
  cream,
  calico,
  blueGrey,
  smokeGrey,
  cinnamon,
  sealPoint,
  bluePoint,
  chocolatePoint,
  goldenSpotted,
  silverSpotted,
}

extension NaturalCoatX on NaturalCoat {
  String get displayName {
    switch (this) {
      case NaturalCoat.gingerTabby:
        return 'Ginger Tabby';
      case NaturalCoat.brownTabby:
        return 'Brown Mackerel Tabby';
      case NaturalCoat.silverTabby:
        return 'Silver Classic Tabby';
      case NaturalCoat.tuxedo:
        return 'Black & White Tuxedo';
      case NaturalCoat.solidBlack:
        return 'Midnight Black';
      case NaturalCoat.snowWhite:
        return 'Pure Snow White';
      case NaturalCoat.cream:
        return 'Warm Cream';
      case NaturalCoat.calico:
        return 'Tricolor Calico';
      case NaturalCoat.blueGrey:
        return 'Russian Blue-Grey';
      case NaturalCoat.smokeGrey:
        return 'Charcoal Smoke';
      case NaturalCoat.cinnamon:
        return 'Cinnamon Chestnut';
      case NaturalCoat.sealPoint:
        return 'Seal Point';
      case NaturalCoat.bluePoint:
        return 'Blue Point';
      case NaturalCoat.chocolatePoint:
        return 'Chocolate Point';
      case NaturalCoat.goldenSpotted:
        return 'Golden Rosette';
      case NaturalCoat.silverSpotted:
        return 'Snow Leopard Silver';
    }
  }

  Color get baseColor {
    switch (this) {
      case NaturalCoat.gingerTabby:
        return const Color(0xFFD98236);
      case NaturalCoat.brownTabby:
        return const Color(0xFF8A6B4F);
      case NaturalCoat.silverTabby:
        return const Color(0xFFB5BAC0);
      case NaturalCoat.tuxedo:
        return const Color(0xFF232529);
      case NaturalCoat.solidBlack:
        return const Color(0xFF1F2126);
      case NaturalCoat.snowWhite:
        return const Color(0xFFF3F1EC);
      case NaturalCoat.cream:
        return const Color(0xFFE8CFA8);
      case NaturalCoat.calico:
        return const Color(0xFFF2ECE4);
      case NaturalCoat.blueGrey:
        return const Color(0xFF7B8594);
      case NaturalCoat.smokeGrey:
        return const Color(0xFF565B64);
      case NaturalCoat.cinnamon:
        return const Color(0xFF9C5B3B);
      case NaturalCoat.sealPoint:
        return const Color(0xFFEAE0D0);
      case NaturalCoat.bluePoint:
        return const Color(0xFFE6E8EC);
      case NaturalCoat.chocolatePoint:
        return const Color(0xFFEDE4D8);
      case NaturalCoat.goldenSpotted:
        return const Color(0xFFD39A4A);
      case NaturalCoat.silverSpotted:
        return const Color(0xFFC8CDD4);
    }
  }

  Color get accentColor {
    switch (this) {
      case NaturalCoat.gingerTabby:
        return const Color(0xFFA64F19);
      case NaturalCoat.brownTabby:
        return const Color(0xFF3E2D20);
      case NaturalCoat.silverTabby:
        return const Color(0xFF474C54);
      case NaturalCoat.tuxedo:
        return const Color(0xFFF5F5F5);
      case NaturalCoat.solidBlack:
        return const Color(0xFF353840);
      case NaturalCoat.snowWhite:
        return const Color(0xFFDCD8CE);
      case NaturalCoat.cream:
        return const Color(0xFFCBA678);
      case NaturalCoat.calico:
        return const Color(0xFFD2722B);
      case NaturalCoat.blueGrey:
        return const Color(0xFF5A6370);
      case NaturalCoat.smokeGrey:
        return const Color(0xFF2E323A);
      case NaturalCoat.cinnamon:
        return const Color(0xFF6B371F);
      case NaturalCoat.sealPoint:
        return const Color(0xFF3B2B23);
      case NaturalCoat.bluePoint:
        return const Color(0xFF606D7E);
      case NaturalCoat.chocolatePoint:
        return const Color(0xFF664430);
      case NaturalCoat.goldenSpotted:
        return const Color(0xFF4D2E16);
      case NaturalCoat.silverSpotted:
        return const Color(0xFF494F58);
    }
  }

  Color get bellyColor {
    switch (this) {
      case NaturalCoat.tuxedo:
      case NaturalCoat.calico:
      case NaturalCoat.snowWhite:
        return const Color(0xFFF8F6F2);
      case NaturalCoat.solidBlack:
        return const Color(0xFF2A2D33);
      case NaturalCoat.gingerTabby:
      case NaturalCoat.cream:
        return const Color(0xFFF4E4CA);
      case NaturalCoat.blueGrey:
      case NaturalCoat.smokeGrey:
        return const Color(0xFFA0A9B5);
      default:
        return const Color(0xFFE5DACB);
    }
  }

  Color get noseColor {
    switch (this) {
      case NaturalCoat.solidBlack:
      case NaturalCoat.tuxedo:
      case NaturalCoat.sealPoint:
      case NaturalCoat.smokeGrey:
        return const Color(0xFF3A3538);
      case NaturalCoat.blueGrey:
      case NaturalCoat.bluePoint:
        return const Color(0xFF595D66);
      case NaturalCoat.brownTabby:
      case NaturalCoat.cinnamon:
      case NaturalCoat.goldenSpotted:
        return const Color(0xFFB5665B);
      default:
        return const Color(0xFFE2949B);
    }
  }

  bool get isTabby =>
      this == NaturalCoat.gingerTabby ||
      this == NaturalCoat.brownTabby ||
      this == NaturalCoat.silverTabby;

  bool get isPointed =>
      this == NaturalCoat.sealPoint ||
      this == NaturalCoat.bluePoint ||
      this == NaturalCoat.chocolatePoint;

  bool get isSpotted =>
      this == NaturalCoat.goldenSpotted || this == NaturalCoat.silverSpotted;

  bool get isTuxedo => this == NaturalCoat.tuxedo;
  bool get isCalico => this == NaturalCoat.calico;
}

enum CatEyeType {
  skyBlue,
  oddEyedBlueAmber,
  oddEyedBlueGreen,
  emeraldGreen,
  warmAmber,
  copperGold,
  hazel,
}

extension CatEyeTypeX on CatEyeType {
  String get displayName {
    switch (this) {
      case CatEyeType.skyBlue:
        return 'Ice Blue Eyes';
      case CatEyeType.oddEyedBlueAmber:
        return 'Odd-Eyed (Blue & Amber)';
      case CatEyeType.oddEyedBlueGreen:
        return 'Odd-Eyed (Blue & Green)';
      case CatEyeType.emeraldGreen:
        return 'Emerald Green Eyes';
      case CatEyeType.warmAmber:
        return 'Warm Amber Eyes';
      case CatEyeType.copperGold:
        return 'Deep Copper Eyes';
      case CatEyeType.hazel:
        return 'Golden Hazel Eyes';
    }
  }

  Color get leftEyeColor {
    switch (this) {
      case CatEyeType.skyBlue:
      case CatEyeType.oddEyedBlueAmber:
      case CatEyeType.oddEyedBlueGreen:
        return const Color(0xFF60C5FF);
      case CatEyeType.emeraldGreen:
        return const Color(0xFF3FD078);
      case CatEyeType.warmAmber:
        return const Color(0xFFF5A623);
      case CatEyeType.copperGold:
        return const Color(0xFFD96B27);
      case CatEyeType.hazel:
        return const Color(0xFFB8A643);
    }
  }

  Color get rightEyeColor {
    switch (this) {
      case CatEyeType.skyBlue:
        return const Color(0xFF60C5FF);
      case CatEyeType.oddEyedBlueAmber:
        return const Color(0xFFF5A623);
      case CatEyeType.oddEyedBlueGreen:
        return const Color(0xFF3FD078);
      case CatEyeType.emeraldGreen:
        return const Color(0xFF3FD078);
      case CatEyeType.warmAmber:
        return const Color(0xFFF5A623);
      case CatEyeType.copperGold:
        return const Color(0xFFD96B27);
      case CatEyeType.hazel:
        return const Color(0xFFB8A643);
    }
  }
}

enum CatPersonality {
  playful,
  sleepyhead,
  curious,
  zoomieGoblin,
  cuddly,
}

extension CatPersonalityX on CatPersonality {
  String get displayName {
    switch (this) {
      case CatPersonality.playful:
        return 'Playful Hunter';
      case CatPersonality.sleepyhead:
        return 'Sunbeam Napper';
      case CatPersonality.curious:
        return 'Curious Scout';
      case CatPersonality.zoomieGoblin:
        return '3AM Zoomie';
      case CatPersonality.cuddly:
        return 'Lap Purrer';
    }
  }
}

enum CatWeaknessStage {
  healthy,
  tired,
  weak,
  criticalWeakest,
}

extension CatWeaknessStageX on CatWeaknessStage {
  String get label {
    switch (this) {
      case CatWeaknessStage.healthy:
        return 'HEALTHY';
      case CatWeaknessStage.tired:
        return 'TIRED';
      case CatWeaknessStage.weak:
        return 'WEAKENING';
      case CatWeaknessStage.criticalWeakest:
        return 'WEAKEST STAGE · CRITICAL';
    }
  }
}

enum CatActivity {
  sitting,
  walking,
  sleeping,
  playing,
  zoomies,
  grooming,
  eating,
  drinking,
  purring,
  newbornNest,
  weak,
}

extension CatActivityX on CatActivity {
  String get label {
    switch (this) {
      case CatActivity.sitting:
        return 'AWAKE · SITTING';
      case CatActivity.walking:
        return 'ROAMING HOUSE';
      case CatActivity.sleeping:
        return 'SLEEPING · ZZZ';
      case CatActivity.playing:
        return 'PLAYING WITH TOYS';
      case CatActivity.zoomies:
        return 'ZOOMIES!!';
      case CatActivity.grooming:
        return 'GROOMING FUR';
      case CatActivity.eating:
        return 'EATING IN KITCHEN';
      case CatActivity.drinking:
        return 'DRINKING WATER';
      case CatActivity.purring:
        return 'PURRING HAPPILY';
      case CatActivity.newbornNest:
        return 'NEWBORN · IN NEST';
      case CatActivity.weak:
        return 'WEAK · NEEDS CARE';
    }
  }
}

class CatProfile {
  final String id;
  final String name;
  final CatBreed breed;
  final NaturalCoat coat;
  final CatEyeType eyeType;
  final CatPersonality personality;
  final int ageDays; // Starts at Day 1 (newborn)
  final int hunger; // 0..100
  final int hydration; // 0..100
  final int mood; // 0..100
  final int health; // 0..100
  final int missedCareDays;
  final String? equippedClothingId;
  final List<String> completedVaccines;
  final String createdAtDate;
  final String lastCareDate;
  final String lastTargetCountedDate;
  final bool rescueWarningActive;
  final String rescueWarningDate;

  const CatProfile({
    required this.id,
    required this.name,
    required this.breed,
    required this.coat,
    required this.eyeType,
    required this.personality,
    this.ageDays = 1,
    this.hunger = 80,
    this.hydration = 80,
    this.mood = 80,
    this.health = 100,
    this.missedCareDays = 0,
    this.equippedClothingId,
    this.completedVaccines = const [],
    required this.createdAtDate,
    required this.lastCareDate,
    this.lastTargetCountedDate = '',
    this.rescueWarningActive = false,
    this.rescueWarningDate = '',
  });

  /// Real feline biological life stage label
  String get lifeStageLabel {
    if (ageDays <= 10) return 'NEWBORN · EYES CLOSED';
    if (ageDays <= 21) return 'NEONATAL · EYES OPENING';
    if (ageDays <= 56) return 'KITTEN';
    if (ageDays <= 180) return 'JUVENILE';
    return 'ADULT CAT';
  }

  /// Real feline growth scale factor from Day 1 newborn (0.42) to Day 180 adult (1.0)
  double get biologicalGrowthScale {
    if (ageDays <= 1) return 0.42;
    if (ageDays <= 21) return 0.42 + ((ageDays - 1) / 20.0) * 0.14; // 0.42 -> 0.56
    if (ageDays <= 60) return 0.56 + ((ageDays - 21) / 39.0) * 0.18; // 0.56 -> 0.74
    if (ageDays <= 180) return 0.74 + ((ageDays - 60) / 120.0) * 0.26; // 0.74 -> 1.0
    return 1.0;
  }

  /// Real kitten biology: eyes closed Day 1-10, opening blue Day 11-35, adult color Day 36+
  bool get eyesClosedByBiology => ageDays <= 10;
  bool get hasBabyBlueEyesByBiology => ageDays > 10 && ageDays <= 35;

  /// Biologically critical missed-day threshold (newborns weaken faster than adults)
  int get criticalMissedDayThreshold => ageDays <= 30 ? 2 : 3;

  CatWeaknessStage get weaknessStage {
    if (health <= 22 ||
        missedCareDays >= criticalMissedDayThreshold ||
        (hunger <= 10 && hydration <= 10)) {
      return CatWeaknessStage.criticalWeakest;
    }
    if (health <= 50 || missedCareDays == criticalMissedDayThreshold - 1 || hunger <= 25 || hydration <= 25) {
      return CatWeaknessStage.weak;
    }
    if (health <= 75 || missedCareDays >= 1 || hunger <= 45 || hydration <= 45) {
      return CatWeaknessStage.tired;
    }
    return CatWeaknessStage.healthy;
  }

  List<VetProcedure> get dueVaccines {
    return VetCatalog.procedures.where((v) {
      if (v.isRepeatable) return false;
      return ageDays >= v.requiredAgeDays && !completedVaccines.contains(v.id);
    }).toList();
  }

  CatProfile copyWith({
    String? name,
    int? ageDays,
    int? hunger,
    int? hydration,
    int? mood,
    int? health,
    int? missedCareDays,
    String? equippedClothingId,
    bool clearClothing = false,
    List<String>? completedVaccines,
    String? lastCareDate,
    String? lastTargetCountedDate,
    bool? rescueWarningActive,
    String? rescueWarningDate,
  }) {
    return CatProfile(
      id: id,
      name: name ?? this.name,
      breed: breed,
      coat: coat,
      eyeType: eyeType,
      personality: personality,
      ageDays: ageDays ?? this.ageDays,
      hunger: (hunger ?? this.hunger).clamp(0, 100),
      hydration: (hydration ?? this.hydration).clamp(0, 100),
      mood: (mood ?? this.mood).clamp(0, 100),
      health: (health ?? this.health).clamp(0, 100),
      missedCareDays: missedCareDays ?? this.missedCareDays,
      equippedClothingId:
          clearClothing ? null : (equippedClothingId ?? this.equippedClothingId),
      completedVaccines: completedVaccines ?? this.completedVaccines,
      createdAtDate: createdAtDate,
      lastCareDate: lastCareDate ?? this.lastCareDate,
      lastTargetCountedDate:
          lastTargetCountedDate ?? this.lastTargetCountedDate,
      rescueWarningActive: rescueWarningActive ?? this.rescueWarningActive,
      rescueWarningDate: rescueWarningDate ?? this.rescueWarningDate,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'breed': breed.name,
        'coat': coat.name,
        'eyeType': eyeType.name,
        'personality': personality.name,
        'ageDays': ageDays,
        'hunger': hunger,
        'hydration': hydration,
        'mood': mood,
        'health': health,
        'missedCareDays': missedCareDays,
        'equippedClothingId': equippedClothingId ?? '',
        'completedVaccines': jsonEncode(completedVaccines),
        'createdAtDate': createdAtDate,
        'lastCareDate': lastCareDate,
        'lastTargetCountedDate': lastTargetCountedDate,
        'rescueWarningActive': rescueWarningActive ? 1 : 0,
        'rescueWarningDate': rescueWarningDate,
      };

  factory CatProfile.fromMap(Map<String, dynamic> map) {
    List<String> vaccines = [];
    final rawV = map['completedVaccines'] as String? ?? '[]';
    try {
      vaccines = (jsonDecode(rawV) as List<dynamic>).map((e) => e.toString()).toList();
    } catch (_) {}

    final cloth = map['equippedClothingId'] as String? ?? '';
    return CatProfile(
      id: map['id'] as String,
      name: map['name'] as String? ?? 'Kitten',
      breed: CatBreed.values.firstWhere(
        (b) => b.name == map['breed'],
        orElse: () => CatBreed.domesticShorthair,
      ),
      coat: NaturalCoat.values.firstWhere(
        (c) => c.name == map['coat'],
        orElse: () => NaturalCoat.gingerTabby,
      ),
      eyeType: CatEyeType.values.firstWhere(
        (e) => e.name == map['eyeType'],
        orElse: () => CatEyeType.warmAmber,
      ),
      personality: CatPersonality.values.firstWhere(
        (p) => p.name == map['personality'],
        orElse: () => CatPersonality.playful,
      ),
      ageDays: (map['ageDays'] as num?)?.toInt() ?? 1,
      hunger: (map['hunger'] as num?)?.toInt() ?? 80,
      hydration: (map['hydration'] as num?)?.toInt() ?? 80,
      mood: (map['mood'] as num?)?.toInt() ?? 80,
      health: (map['health'] as num?)?.toInt() ?? 100,
      missedCareDays: (map['missedCareDays'] as num?)?.toInt() ?? 0,
      equippedClothingId: cloth.isEmpty ? null : cloth,
      completedVaccines: vaccines,
      createdAtDate: map['createdAtDate'] as String? ?? '',
      lastCareDate: map['lastCareDate'] as String? ?? '',
      lastTargetCountedDate: map['lastTargetCountedDate'] as String? ?? '',
      rescueWarningActive: ((map['rescueWarningActive'] as num?)?.toInt() ?? 0) == 1,
      rescueWarningDate: map['rescueWarningDate'] as String? ?? '',
    );
  }

  /// Generates a brand new Day-1 kitten with breed-authentic natural coat & randomized distinctive features
  static CatProfile createRandomized({
    required CatBreed breed,
    required String name,
    required String todayKey,
  }) {
    final rng = Random();
    final coats = breed.allowedCoats;
    final coat = coats[rng.nextInt(coats.length)];

    // Natural eye genetics (Ragdolls & Siamese strongly favor blue; white/bicolor have higher odd-eyed chance)
    CatEyeType eyeType;
    if (breed == CatBreed.siamese || breed == CatBreed.ragdoll) {
      eyeType = rng.nextDouble() < 0.80
          ? CatEyeType.skyBlue
          : CatEyeType.oddEyedBlueAmber;
    } else if (coat == NaturalCoat.snowWhite || coat == NaturalCoat.tuxedo || coat == NaturalCoat.calico) {
      final pool = [
        CatEyeType.oddEyedBlueAmber,
        CatEyeType.oddEyedBlueGreen,
        CatEyeType.skyBlue,
        CatEyeType.emeraldGreen,
        CatEyeType.warmAmber,
      ];
      eyeType = pool[rng.nextInt(pool.length)];
    } else {
      const pool = CatEyeType.values;
      eyeType = pool[rng.nextInt(pool.length)];
    }

    final personality = CatPersonality.values[rng.nextInt(CatPersonality.values.length)];
    final id = 'cat_${DateTime.now().millisecondsSinceEpoch}_${rng.nextInt(9999)}';

    return CatProfile(
      id: id,
      name: name.trim().isEmpty ? breed.displayName : name.trim(),
      breed: breed,
      coat: coat,
      eyeType: eyeType,
      personality: personality,
      ageDays: 1,
      hunger: 85,
      hydration: 85,
      mood: 85,
      health: 100,
      missedCareDays: 0,
      createdAtDate: todayKey,
      lastCareDate: todayKey,
    );
  }
}

enum StoreCategory {
  water,
  dryFood,
  wetFood,
  treats,
  toys,
  beds,
  clothes,
}

extension StoreCategoryX on StoreCategory {
  String get label {
    switch (this) {
      case StoreCategory.water:
        return 'WATER';
      case StoreCategory.dryFood:
        return 'DRY FOOD';
      case StoreCategory.wetFood:
        return 'WET FOOD';
      case StoreCategory.treats:
        return 'TREATS';
      case StoreCategory.toys:
        return 'TOYS';
      case StoreCategory.beds:
        return 'BEDS';
      case StoreCategory.clothes:
        return 'CLOTHES';
    }
  }

  bool get isConsumable =>
      this == StoreCategory.water ||
      this == StoreCategory.dryFood ||
      this == StoreCategory.wetFood ||
      this == StoreCategory.treats;
}

class CatStoreItem {
  final String id;
  final String name;
  final String description;
  final StoreCategory category;
  final int price;
  final int hungerDelta;
  final int hydrationDelta;
  final int moodDelta;
  final int healthDelta;
  final IconData icon;

  const CatStoreItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    this.hungerDelta = 0,
    this.hydrationDelta = 0,
    this.moodDelta = 0,
    this.healthDelta = 0,
    required this.icon,
  });
}

class CatStoreCatalog {
  static const List<CatStoreItem> items = [
    // WATER
    CatStoreItem(
      id: 'water_fresh',
      name: 'Fresh Water Bowl',
      description: 'Clean filtered hydration (+30 Water, +4 Health)',
      category: StoreCategory.water,
      price: 10,
      hydrationDelta: 30,
      healthDelta: 4,
      icon: Icons.water_drop_rounded,
    ),
    CatStoreItem(
      id: 'water_fountain',
      name: 'Spring Fountain Refill',
      description: 'Running oxygen-rich water (+55 Water, +8 Mood)',
      category: StoreCategory.water,
      price: 20,
      hydrationDelta: 55,
      moodDelta: 8,
      healthDelta: 6,
      icon: Icons.opacity_rounded,
    ),
    CatStoreItem(
      id: 'water_broth',
      name: 'Hydrating Bone Broth',
      description: 'Electrolyte recovery broth (+65 Water, +15 Health)',
      category: StoreCategory.water,
      price: 35,
      hungerDelta: 10,
      hydrationDelta: 65,
      healthDelta: 15,
      icon: Icons.soup_kitchen_rounded,
    ),

    // DRY FOOD
    CatStoreItem(
      id: 'dry_kitten_kibble',
      name: 'Kitten Growth Kibble',
      description: 'Balanced daily dry meal (+28 Hunger, +5 Health)',
      category: StoreCategory.dryFood,
      price: 15,
      hungerDelta: 28,
      healthDelta: 5,
      icon: Icons.rice_bowl_rounded,
    ),
    CatStoreItem(
      id: 'dry_salmon_crunch',
      name: 'Wild Salmon Crunch',
      description: 'Omega-3 coat nourishment (+42 Hunger, +8 Health)',
      category: StoreCategory.dryFood,
      price: 28,
      hungerDelta: 42,
      moodDelta: 6,
      healthDelta: 8,
      icon: Icons.set_meal_rounded,
    ),

    // WET FOOD
    CatStoreItem(
      id: 'wet_tuna_gravy',
      name: 'Tuna in Gravy Pouch',
      description: 'Moisture-rich wet meal (+40 Hunger, +22 Water, +10 Mood)',
      category: StoreCategory.wetFood,
      price: 30,
      hungerDelta: 40,
      hydrationDelta: 22,
      moodDelta: 10,
      healthDelta: 8,
      icon: Icons.lunch_dining_rounded,
    ),
    CatStoreItem(
      id: 'wet_chicken_pate',
      name: 'Gourmet Chicken Paté',
      description: 'High-protein recovery wet food (+55 Hunger, +28 Water, +16 Health)',
      category: StoreCategory.wetFood,
      price: 45,
      hungerDelta: 55,
      hydrationDelta: 28,
      moodDelta: 12,
      healthDelta: 16,
      icon: Icons.restaurant_rounded,
    ),

    // TREATS
    CatStoreItem(
      id: 'treat_minnows',
      name: 'Freeze-Dried Minnows',
      description: 'Crunchy reward snack (+12 Hunger, +22 Mood)',
      category: StoreCategory.treats,
      price: 18,
      hungerDelta: 12,
      moodDelta: 22,
      icon: Icons.bakery_dining_rounded,
    ),
    CatStoreItem(
      id: 'treat_churu',
      name: 'Creamy Lickable Tube',
      description: 'Instant purr booster (+15 Hunger, +15 Water, +32 Mood)',
      category: StoreCategory.treats,
      price: 25,
      hungerDelta: 15,
      hydrationDelta: 15,
      moodDelta: 32,
      icon: Icons.icecream_rounded,
    ),

    // TOYS (Permanent 3D room items)
    CatStoreItem(
      id: 'toy_yarn',
      name: '3D Yarn Ball',
      description: 'Rolls around the room for spontaneous batting sessions',
      category: StoreCategory.toys,
      price: 55,
      moodDelta: 15,
      icon: Icons.sports_baseball_rounded,
    ),
    CatStoreItem(
      id: 'toy_mouse',
      name: 'Catnip Plush Mouse',
      description: 'Triggers playful pouncing & hunting behavior',
      category: StoreCategory.toys,
      price: 75,
      moodDelta: 20,
      icon: Icons.pest_control_rodent_rounded,
    ),
    CatStoreItem(
      id: 'toy_laser',
      name: 'Auto Laser Dot',
      description: 'Sparks high-energy zoomies across the 3D floor',
      category: StoreCategory.toys,
      price: 110,
      moodDelta: 25,
      icon: Icons.flare_rounded,
    ),

    // BEDS (Permanent 3D room items)
    CatStoreItem(
      id: 'bed_box',
      name: 'Cardboard Nap Box',
      description: 'Classic feline favorite rendered in 3D for naps',
      category: StoreCategory.beds,
      price: 60,
      moodDelta: 15,
      icon: Icons.inventory_2_rounded,
    ),
    CatStoreItem(
      id: 'bed_donut',
      name: 'Plush Donut Cushion',
      description: 'Warm circular 3D bed for deep restorative naps',
      category: StoreCategory.beds,
      price: 120,
      moodDelta: 25,
      healthDelta: 10,
      icon: Icons.bed_rounded,
    ),
    CatStoreItem(
      id: 'bed_tree',
      name: 'Deluxe Cat Condo',
      description: 'Elevated perch & cozy base in the 3D sanctuary',
      category: StoreCategory.beds,
      price: 190,
      moodDelta: 35,
      healthDelta: 12,
      icon: Icons.castle_rounded,
    ),

    // CLOTHES (Wearable on the 3D Cat!)
    CatStoreItem(
      id: 'cloth_bandana',
      name: 'Neo-Yellow Bandana',
      description: 'Crisp KINETIC neckerchief worn in 3D',
      category: StoreCategory.clothes,
      price: 65,
      icon: Icons.checkroom_rounded,
    ),
    CatStoreItem(
      id: 'cloth_sweater',
      name: 'Mint Knit Sweater',
      description: 'Cozy winter torso sweater rendered on your cat',
      category: StoreCategory.clothes,
      price: 115,
      icon: Icons.dry_cleaning_rounded,
    ),
    CatStoreItem(
      id: 'cloth_bowtie',
      name: 'Crimson Bow Tie',
      description: 'Sharp formal bow tie under the chin',
      category: StoreCategory.clothes,
      price: 85,
      icon: Icons.style_rounded,
    ),
    CatStoreItem(
      id: 'cloth_cape',
      name: 'Focus Guardian Cape',
      description: 'Royal crimson & gold cape draped on your cat',
      category: StoreCategory.clothes,
      price: 160,
      icon: Icons.auto_awesome_rounded,
    ),
  ];

  static CatStoreItem? byId(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }
}

class VetProcedure {
  final String id;
  final String name;
  final String description;
  final int requiredAgeDays;
  final int cost;
  final int healthRestore;
  final int hydrationRestore;
  final bool isRepeatable;

  const VetProcedure({
    required this.id,
    required this.name,
    required this.description,
    required this.requiredAgeDays,
    required this.cost,
    this.healthRestore = 25,
    this.hydrationRestore = 0,
    this.isRepeatable = false,
  });
}

class VetCatalog {
  static const List<VetProcedure> procedures = [
    VetProcedure(
      id: 'deworm_14',
      name: 'Newborn Check & Deworming',
      description: 'Required at Day 14 · protects early kitten growth',
      requiredAgeDays: 14,
      cost: 35,
      healthRestore: 20,
    ),
    VetProcedure(
      id: 'fvrcp_1',
      name: 'FVRCP Core Vaccine (Dose 1)',
      description: 'Required at Day 42 (6 weeks) · essential immunity',
      requiredAgeDays: 42,
      cost: 55,
      healthRestore: 25,
    ),
    VetProcedure(
      id: 'fvrcp_2',
      name: 'FVRCP Core Vaccine (Dose 2)',
      description: 'Required at Day 63 (9 weeks) · booster immunity',
      requiredAgeDays: 63,
      cost: 60,
      healthRestore: 25,
    ),
    VetProcedure(
      id: 'rabies_84',
      name: 'Rabies + FVRCP Final Shot',
      description: 'Required at Day 84 (12 weeks) · full kitten protection',
      requiredAgeDays: 84,
      cost: 75,
      healthRestore: 30,
    ),
    VetProcedure(
      id: 'felv_120',
      name: 'FeLV Preventive Vaccine',
      description: 'Required at Day 120 · long-term vitality shield',
      requiredAgeDays: 120,
      cost: 80,
      healthRestore: 30,
    ),
    VetProcedure(
      id: 'vet_recovery',
      name: 'Vet Consultation & IV Recovery',
      description: 'Repeatable doctor visit · restores +55 Health & +45 Water',
      requiredAgeDays: 1,
      cost: 50,
      healthRestore: 55,
      hydrationRestore: 45,
      isRepeatable: true,
    ),
  ];
}

/// Shared duration formatter: displays Hours & Minutes cleanly (e.g., 8H 51M, 25M, 0M)
String formatHoursMinutes(int totalMinutes) {
  if (totalMinutes <= 0) return '0M';
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  if (h == 0) return '${m}M';
  if (m == 0) return '${h}H';
  return '${h}H ${m.toString().padLeft(2, '0')}M';
}

/// Session Coin Formula: scales with duration & rewards deeper sessions
int calculateSessionCoins(int minutes) {
  if (minutes < 1) return 0;
  if (minutes >= 60) return (minutes * 3.0).round();
  if (minutes >= 30) return (minutes * 2.5).round();
  return minutes * 2;
}
