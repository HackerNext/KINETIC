import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BrutalColors {
  BrutalColors._();

  static const Color bgPitch = Color(0xFF0D0D0D);
  static const Color surfaceCharcoal = Color(0xFF121212);
  static const Color accentYellow = Color(0xFFFCD34D);
  static const Color accentMint = Color(0xFF4ADE80);
  static const Color starkWhite = Color(0xFFFFFFFF);
  static const Color pureBlack = Color(0xFF000000);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color mutedGray = Color(0xFF9CA3AF);
}

class BrutalTypography {
  BrutalTypography._();

  static TextStyle display(double size, {Color color = BrutalColors.starkWhite}) {
    return GoogleFonts.archivoBlack(
      fontSize: size,
      color: color,
      letterSpacing: -1.5,
      height: 1.0,
    );
  }

  static TextStyle mono(
    double size, {
    Color color = BrutalColors.starkWhite,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 0.5,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      color: color,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle body(
    double size, {
    Color color = BrutalColors.starkWhite,
    FontWeight weight = FontWeight.w500,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: 1.38,
    );
  }
}

class BrutalTheme {
  BrutalTheme._();

  static ThemeData build() {
    return ThemeData(
      useMaterial3: false,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: BrutalColors.bgPitch,
      primaryColor: BrutalColors.accentYellow,
      canvasColor: BrutalColors.bgPitch,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      splashColor: Colors.transparent,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: BrutalColors.bgPitch,
        elevation: 0,
      ),
    );
  }
}
