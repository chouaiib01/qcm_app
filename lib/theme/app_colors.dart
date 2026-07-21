import 'package:flutter/material.dart';

/// Centralized color tokens for the QCM App.
///
/// Every screen MUST pull colors from this file so the visual language
/// stays consistent. Do not hardcode hex values in screens or widgets.
///
/// Brand: Purple (#7C3AED primary, #A855F7 secondary)
/// Background: White (#FFFFFF)
/// Cards: Very light purple tint
/// Text: Dark gray/black
/// Accent: Golden glow for achievements and XP
class AppColors {
  AppColors._();

  // ── Brand Purple Scale ─────────────────────────────
  static const Color purple50  = Color(0xFFF5F1FF);
  static const Color purple100 = Color(0xFFEDE4FF);
  static const Color purple200 = Color(0xFFD9C4FF);
  static const Color purple300 = Color(0xFFBFA4FF);
  static const Color purple400 = Color(0xFFA684FF);

  /// Primary brand color requested by design brief.
  static const Color purple    = Color(0xFF7C3AED);

  /// Secondary brand color requested by design brief.
  static const Color purpleLight = Color(0xFFA855F7);

  static const Color purple600 = Color(0xFF7C3AED);
  static const Color purple700 = Color(0xFF6D28D9);
  static const Color purple800 = Color(0xFF5B21B6);
  static const Color purple900 = Color(0xFF4C1D95);

  // ── Golden Accent (XP / achievements) ──────────────
  static const Color gold      = Color(0xFFFACC15);
  static const Color goldLight = Color(0xFFFEF3C7);
  static const Color goldDark  = Color(0xFFD97706);

  // ── Surfaces ───────────────────────────────────────
  static const Color background     = Color(0xFFFAF8FF);
  static const Color surface        = Color(0xFFFFFFFF);
  static const Color surfaceAlt     = Color(0xFFF4F1FB);
  static const Color cardTint       = Color(0xFFF7F4FF);
  static const Color border         = Color(0xFFEDE7F6);
  static const Color borderStrong   = Color(0xFFDDD3F0);

  // ── Text ───────────────────────────────────────────
  static const Color textPrimary    = Color(0xFF1A1330);
  static const Color textSecondary  = Color(0xFF6B6580);
  static const Color textMuted      = Color(0xFF9A93AE);
  static const Color textOnDark     = Color(0xFFFFFFFF);
  static const Color textOnDarkMuted= Color(0xCCFFFFFF);

  // ── Semantic / Status ──────────────────────────────
  static const Color success      = Color(0xFF22C55E);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color error        = Color(0xFFEF4444);
  static const Color errorLight   = Color(0xFFFEE2E2);
  static const Color warning      = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color info         = Color(0xFF3B82F6);
  static const Color infoLight    = Color(0xFFDBEAFE);

  // ── Quiz Feedback ──────────────────────────────────
  static const Color correct        = success;
  static const Color correctSoft    = successLight;
  static const Color wrong          = error;
  static const Color wrongSoft      = errorLight;
  static const Color points         = gold;
  static const Color pointsSoft     = goldLight;

  // ── Subject accents ────────────────────────────────
  static const Color subjectMath    = Color(0xFF7C3AED);
  static const Color subjectPhysics = Color(0xFF3B82F6);
  static const Color subjectBio     = Color(0xFF22C55E);
  static const Color subjectHistory = Color(0xFFF59E0B);

  // ── Gradients ──────────────────────────────────────
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [purple400, purple, purple800],
  );

  static const LinearGradient brandGradientSoft = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [purple100, purple200],
  );

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFB79CFF), Color(0xFF7C3AED), Color(0xFF4C1D95)],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF7F4FF)],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFDE68A), Color(0xFFF59E0B), Color(0xFFD97706)],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFFAF8FF)],
  );

  /// Subtle purple wash for app backdrops.
  static const LinearGradient backdropWash = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFAF5FF), Color(0xFFFFFFFF)],
  );

  // ── Shadows (purple-tinted, premium feel) ──────────
  static List<BoxShadow> shadowSm = [
    BoxShadow(
      color: Color(0x147C3AED),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> shadowMd = [
    BoxShadow(
      color: Color(0x1A7C3AED),
      blurRadius: 20,
      offset: const Offset(0, 10),
    ),
  ];

  static List<BoxShadow> shadowLg = [
    BoxShadow(
      color: Color(0x2E7C3AED),
      blurRadius: 28,
      offset: const Offset(0, 16),
    ),
  ];

  static List<BoxShadow> shadowGlow = [
    BoxShadow(
      color: Color(0x597C3AED),
      blurRadius: 32,
      offset: const Offset(0, 12),
    ),
  ];

  static List<BoxShadow> shadowGold = [
    BoxShadow(
      color: Color(0x4DF59E0B),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  // ── Backwards-compat aliases for legacy code ───────
  static const Color cardBorder = border;
}