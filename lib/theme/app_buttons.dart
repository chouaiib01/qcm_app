import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

/// Brand-colored pill button with subtle press-scale, premium gradient,
/// and soft glow shadow.
///
/// Use this for the single most important action on a screen (e.g.
/// "Get Started", "Save").
class AppPrimaryButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Gradient? gradient;
  final double height;
  final double radius;
  final bool expand;
  final bool loading;
  final Color? color;

  const AppPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.gradient,
    this.height = 60,
    this.radius = 30,
    this.expand = true,
    this.loading = false,
    this.color,
  });

  @override
  State<AppPrimaryButton> createState() => _AppPrimaryButtonState();
}

class _AppPrimaryButtonState extends State<AppPrimaryButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null || widget.loading;
    final gradient = widget.gradient ??
        (widget.color != null
            ? LinearGradient(
                colors: [widget.color!, widget.color!.withValues(alpha: 0.85)],
              )
            : AppColors.brandGradient);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 1 - (_controller.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Opacity(
        opacity: disabled ? 0.55 : 1,
        child: Container(
          height: widget.height,
          width: widget.expand ? double.infinity : null,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: disabled ? const [] : AppColors.shadowGlow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(widget.radius),
              onTap: disabled
                  ? null
                  : () {
                      _controller.forward().then((_) => _controller.reverse());
                      widget.onPressed?.call();
                    },
              child: Center(
                child: widget.loading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.4,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(widget.label, style: AppTextStyles.button),
                          if (widget.icon != null) ...[
                            const SizedBox(width: 10),
                            Icon(widget.icon, color: Colors.white, size: 20),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined / tinted secondary button. Use for "less-important" actions
/// like "Sign in", "Maybe later".
class AppSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  final double height;

  const AppSecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.color = AppColors.purple700,
    this.height = 54,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: onPressed,
          child: Ink(
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(height / 2),
              border: Border.all(color: color.withValues(alpha: 0.4), width: 1.2),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: color, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: AppTextStyles.subheading.copyWith(
                      color: color,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plain text button (no background) for tertiary actions.
class AppTextButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final FontWeight? fontWeight;
  final double fontSize;

  const AppTextButton({
    super.key,
    required this.label,
    this.onPressed,
    this.color = AppColors.purple700,
    this.fontWeight,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: AppTextStyles.subheading.copyWith(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight ?? FontWeight.w700,
        ),
      ),
    );
  }
}

// â”€â”€ Backwards-compat aliases for existing widgets â”€â”€â”€â”€â”€â”€
/// Legacy alias kept so older imports keep compiling.
class PrimaryButton extends AppPrimaryButton {
  const PrimaryButton({
    super.key,
    required super.label,
    super.icon,
    super.onPressed,
    super.gradient,
    super.height,
    super.radius,
    super.expand,
    super.loading,
  });
}

class SecondaryButton extends AppSecondaryButton {
  const SecondaryButton({
    super.key,
    required super.label,
    super.icon,
    super.onPressed,
    super.color,
    super.height,
  });
}