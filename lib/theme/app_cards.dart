import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Premium soft white card with optional tap handler, gradient and shadow.
///
/// This is the default container used across Home, Quiz, Profile, Leaderboard
/// and Friend screens. It guarantees consistent corner radii, shadows, and
/// surface tint.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? color;
  final double radius;
  final double elevation;
  final Border? border;
  final bool glow;
  final Clip clipBehavior;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin,
    this.onTap,
    this.gradient,
    this.color,
    this.radius = AppSpacing.radiusLg,
    this.elevation = 0,
    this.border,
    this.glow = false,
    this.clipBehavior = Clip.antiAlias,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: gradient == null ? (color ?? AppColors.surface) : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: border ?? Border.all(color: AppColors.border, width: 1),
      boxShadow: [
        if (elevation == 1) ...AppColors.shadowSm,
        if (elevation == 2) ...AppColors.shadowMd,
        if (elevation == 3) ...AppColors.shadowLg,
        if (glow) ...AppColors.shadowGlow,
      ],
    );

    final content = Container(
      margin: margin,
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}

/// Accent / feature card with a colored icon header. Used for "Daily
/// Challenge", "Friend Challenges", "Leaderboard" tiles on Home.
class AppFeatureCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color accent;
  final String? badge;
  final VoidCallback? onTap;
  final Widget? trailing;

  const AppFeatureCard({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.accent = AppColors.purple600,
    this.badge,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      elevation: 1,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accent.withValues(alpha: 0.16), accent.withValues(alpha: 0.06)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(icon, color: accent, size: 24),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: AppTextStyles.subheading,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.goldLight,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Text(
                          badge!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.goldDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: AppTextStyles.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ] else
            Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 22),
        ],
      ),
    );
  }
}

/// Large hero card for top-of-screen content (e.g. daily challenge banner).
class AppHeroCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Gradient gradient;
  final VoidCallback? onTap;
  final Widget? trailing;

  const AppHeroCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.gradient = AppColors.brandGradient,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        child: Ink(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
            boxShadow: AppColors.shadowGlow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Row(
              children: [
                if (icon != null)
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3), width: 1.2),
                    ),
                    child: Icon(icon, color: Colors.white, size: 28),
                  ),
                if (icon != null) const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.h2.copyWith(color: Colors.white),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: AppTextStyles.body.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill-style chip / tag (e.g. "ðŸ”¥ 5 day streak", "Math", "Hard").
class AppChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  final Color? background;
  final double fontSize;

  const AppChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.background,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.purple700;
    final bg = background ?? AppColors.purple50;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: fg.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: fg, size: fontSize + 3),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: fontSize,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Backwards-compat: keep old stat card usable.
/// New code should prefer `AppFeatureCard` or `AppCard`.
class PremiumStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? trend;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;
  final int flex;

  const PremiumStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.trend,
    this.accent = AppColors.purple600,
    this.onTap,
    this.flex = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: AppCard(
        onTap: onTap,
        elevation: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accent, size: 18),
                ),
                if (trend != null)
                  Text(
                    trend!,
                    style: AppTextStyles.caption.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.0,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: AppTextStyles.body),
          ],
        ),
      ),
    );
  }
}