import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const _paper = Color(0xFFF6F1EA);
  static const _ink = Color(0xFF121212);
  static const _mutedInk = Color(0xFF6A665F);
  static const _card = Color(0xFFFFFFFF);
  static const _accent = Color(0xFFF06A4E);
  static const _outline = Color(0xFFE9E0D6);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _accent,
        brightness: Brightness.light,
        primary: _accent,
        surface: _card,
      ),
      scaffoldBackgroundColor: _paper,
    );

    final textTheme = GoogleFonts.quicksandTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.quicksand(
        textStyle: base.textTheme.displayLarge?.copyWith(
          color: _ink,
          fontWeight: FontWeight.w700,
          height: 0.95,
          letterSpacing: -0.8,
        ),
      ),
      displayMedium: GoogleFonts.quicksand(
        textStyle: base.textTheme.displayMedium?.copyWith(
          color: _ink,
          fontWeight: FontWeight.w700,
          height: 0.95,
          letterSpacing: -0.5,
        ),
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      cardTheme: const CardThemeData(
        color: _card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          side: BorderSide(color: _outline, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(color: _outline, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: _mutedInk),
      chipTheme: base.chipTheme.copyWith(
        side: const BorderSide(color: _outline),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: _ink,
          letterSpacing: 0.9,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

