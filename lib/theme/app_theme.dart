import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Global design tokens for the QCM App — single source of truth.
///
/// Every screen pulls colors, gradients, spacing, radii, and text styles
/// from this file (and its sub-files) so the visual language stays
/// consistent across the entire app.
export 'app_colors.dart';
export 'app_spacing.dart';
export 'app_text_styles.dart';
export 'app_buttons.dart';
export 'app_cards.dart';

class AppTheme {
  AppTheme._();

  // ── Backwards-compat alias map ──────────────────────
  // Existing screens/widgets imported `AppTheme.purple600`, `AppTheme.body`,
  // etc. We expose the new tokens under the same names so the rest of the
  // app continues to compile.
  static const Color purple50   = AppColors.purple50;
  static const Color purple100  = AppColors.purple100;
  static const Color purple200  = AppColors.purple200;
  static const Color purple300  = AppColors.purple300;
  static const Color purple400  = AppColors.purple400;
  static const Color purple500  = AppColors.purpleLight;
  static const Color purple600  = AppColors.purple600;
  static const Color purple700  = AppColors.purple700;
  static const Color purple800  = AppColors.purple800;
  static const Color purple900  = AppColors.purple900;

  static const Color background     = AppColors.background;
  static const Color surface        = AppColors.surface;
  static const Color surfaceAlt     = AppColors.surfaceAlt;
  static const Color border         = AppColors.border;
  static const Color borderStrong   = AppColors.borderStrong;
  static const Color cardBorder     = AppColors.cardBorder;
  static const Color textPrimary    = AppColors.textPrimary;
  static const Color textSecondary  = AppColors.textSecondary;
  static const Color textMuted      = AppColors.textMuted;
  static const Color textOnDark     = AppColors.textOnDark;
  static const Color textOnDarkMuted= AppColors.textOnDarkMuted;

  static const Color success      = AppColors.success;
  static const Color successLight = AppColors.successLight;
  static const Color error        = AppColors.error;
  static const Color errorLight   = AppColors.errorLight;
  static const Color warning      = AppColors.warning;
  static const Color warningLight = AppColors.warningLight;
  static const Color info         = AppColors.info;
  static const Color infoLight    = AppColors.infoLight;

  static const Color correct     = AppColors.correct;
  static const Color correctSoft = AppColors.correctSoft;
  static const Color wrong       = AppColors.wrong;
  static const Color wrongSoft   = AppColors.wrongSoft;
  static const Color points      = AppColors.points;
  static const Color pointsSoft  = AppColors.pointsSoft;

  static const LinearGradient brandGradient     = AppColors.brandGradient;
  static const LinearGradient brandGradientSoft = AppColors.brandGradientSoft;
  static const LinearGradient headerGradient    = AppColors.headerGradient;
  static const LinearGradient cardGradient      = AppColors.cardGradient;

  // Subject colors
  static const Color subjectMath    = AppColors.subjectMath;
  static const Color subjectPhysics = AppColors.subjectPhysics;
  static const Color subjectBio     = AppColors.subjectBio;
  static const Color subjectHistory = AppColors.subjectHistory;
  static const Color mathColor    = AppColors.subjectMath;
  static const Color physicsColor = AppColors.subjectPhysics;
  static const Color bioColor     = AppColors.subjectBio;
  static const Color historyColor = AppColors.subjectHistory;

  // Spacing
  static const double space1  = AppSpacing.space1;
  static const double space2  = AppSpacing.space2;
  static const double space3  = AppSpacing.space3;
  static const double space4  = AppSpacing.space4;
  static const double space5  = AppSpacing.space5;
  static const double space6  = AppSpacing.space6;
  static const double space7  = AppSpacing.space7;
  static const double space8  = AppSpacing.space8;
  static const double space10 = AppSpacing.space10;
  static const double space12 = AppSpacing.space12;

  // Radii
  static const double radiusSm   = AppSpacing.radiusSm;
  static const double radiusMd   = AppSpacing.radiusMd;
  static const double radiusLg   = AppSpacing.radiusLg;
  static const double radiusXl   = AppSpacing.radiusXl;
  static const double radiusPill = AppSpacing.radiusPill;

  // Durations
  static const Duration durFast   = AppSpacing.durFast;
  static const Duration durNormal = AppSpacing.durNormal;
  static const Duration durSlow   = AppSpacing.durSlow;

  // Shadows
  static List<BoxShadow> shadowSm(BuildContext context)   => AppColors.shadowSm;
  static List<BoxShadow> shadowMd(BuildContext context)   => AppColors.shadowMd;
  static List<BoxShadow> shadowLg(BuildContext context)   => AppColors.shadowLg;
  static List<BoxShadow> shadowGlow(BuildContext context) => AppColors.shadowGlow;

  // Typography — delegating to AppTextStyles
  static TextStyle get displayLarge   => AppTextStyles.displayLarge;
  static TextStyle get displayMedium  => AppTextStyles.displayMedium;
  static TextStyle get heading        => AppTextStyles.heading;
  static TextStyle get subheading     => AppTextStyles.subheading;
  static TextStyle get title          => AppTextStyles.title;
  static TextStyle get body           => AppTextStyles.body;
  static TextStyle get bodyBold       => AppTextStyles.bodyBold;
  static TextStyle get caption        => AppTextStyles.caption;
  static TextStyle get label          => AppTextStyles.label;
  static TextStyle get button         => AppTextStyles.button;

  // Helper: safely get the text theme, falling back to default if Google Fonts fails
  static TextTheme _safeTextTheme() {
    try {
      return GoogleFonts.spaceGroteskTextTheme();
    } catch (_) {
      return ThemeData.light().textTheme;
    }
  }

  // ── Material ThemeData ───────────────────────────
  static ThemeData get themeData => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.purple600,
          brightness: Brightness.light,
          primary: AppColors.purple600,
          secondary: AppColors.purpleLight,
          surface: AppColors.surface,
          error: AppColors.error,
        ),
        textTheme: _safeTextTheme().apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        ),
        splashFactory: InkSparkle.splashFactory,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          foregroundColor: AppColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      );
}
