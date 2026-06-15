import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ─── Background Colors ───────────────────────────
  static const Color background   = Color(0xFF0B1426);
  static const Color surface      = Color(0xFF1A2440);
  static const Color cardBorder   = Color(0xFF2A3550);

  // ─── Accent Colors ───────────────────────────────
  static const Color correct      = Color(0xFF4ECDC4); // teal  → correct answer
  static const Color wrong        = Color(0xFFF87171); // red   → wrong answer
  static const Color points       = Color(0xFFF5A623); // amber → points & levels

  // ─── Text Colors ─────────────────────────────────
  static const Color textPrimary  = Color(0xFFE8EBF0);
  static const Color textSecondary= Color(0xFF9BA8C0);
  static const Color textMuted    = Color(0xFF6B7A99);

  // ─── Subject Colors ───────────────────────────────
  static const Color mathColor    = Color(0xFF4ECDC4);
  static const Color historyColor = Color(0xFFF5A623);
  static const Color bioColor     = Color(0xFFA78BFA);
  static const Color physicsColor = Color(0xFFF87171);

  // ─── Text Styles ──────────────────────────────────
  static TextStyle get heading => GoogleFonts.spaceGrotesk(
    fontSize: 24, fontWeight: FontWeight.w700, color: textPrimary,
  );

  static TextStyle get subheading => GoogleFonts.spaceGrotesk(
    fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary,
  );

  static TextStyle get body => GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w400, color: textSecondary,
  );

  static TextStyle get label => GoogleFonts.spaceGrotesk(
    fontSize: 12, fontWeight: FontWeight.w600,
    color: textMuted, letterSpacing: 0.8,
  );

  // ─── App Theme ────────────────────────────────────
  static ThemeData get theme => ThemeData(
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.dark(surface: surface),
    textTheme: GoogleFonts.spaceGroteskTextTheme().apply(
      bodyColor: textPrimary,
      displayColor: textPrimary,
    ),
    useMaterial3: true,
  );
}