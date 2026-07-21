import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/professor_nova_widget.dart';
import 'login_screen.dart';
import 'home_screen.dart';

/// Welcome Screen — "Master Your Studies".
///
/// Premium, modern, gamified landing screen. Uses the unified design system:
///   - White background with subtle purple wash
///   - Floating Professor Nova mascot with glow halo
///   - Staggered fade-in for headline / subtitle / features
///   - Gradient primary CTA, outlined secondary CTA
///   - Soft floating shapes in background for depth
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late final AnimationController _bgFloat = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat(reverse: true);

  late final Animation<double> _logoAnim = CurvedAnimation(
    parent: _entry,
    curve: const Interval(0.0, 0.4, curve: Curves.easeOutBack),
  );

  late final Animation<double> _titleAnim = CurvedAnimation(
    parent: _entry,
    curve: const Interval(0.25, 0.65, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _subAnim = CurvedAnimation(
    parent: _entry,
    curve: const Interval(0.35, 0.75, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _featuresAnim = CurvedAnimation(
    parent: _entry,
    curve: const Interval(0.5, 0.9, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _buttonsAnim = CurvedAnimation(
    parent: _entry,
    curve: const Interval(0.65, 1.0, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _entry.dispose();
    _bgFloat.dispose();
    super.dispose();
  }

  void _openLogin() {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, anim, __, child) {
          final t = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: t,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(t),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _continueAsGuest() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, __, ___) => const HomeScreen(isGuest: true),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── 1. Soft purple gradient + floating shapes ──
          const _BackdropWash(),
          const _FloatingShapes(),

          // ── 2. Foreground content ──
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  _TopBar(logoAnim: _logoAnim),
                  SizedBox(height: mq.size.height * 0.04),
                  _MascotBlock(logoAnim: _logoAnim, bgFloat: _bgFloat),
                  SizedBox(height: mq.size.height * 0.03),
                  _Headline(titleAnim: _titleAnim, subAnim: _subAnim),
                  const SizedBox(height: 22),
                  _FeatureGrid(featuresAnim: _featuresAnim),
                  const Spacer(),
                  _ButtonsBlock(
                    buttonsAnim: _buttonsAnim,
                    onPrimary: _openLogin,
                    onSecondary: _continueAsGuest,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TOP BAR — Logo + name
// ─────────────────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final Animation<double> logoAnim;
  const _TopBar({required this.logoAnim});

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: logoAnim,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppColors.shadowGlow,
            ),
            alignment: Alignment.center,
            child: const Text(
              'Q',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22,
                height: 1,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'QCM',
            style: AppTextStyles.h2.copyWith(letterSpacing: 2),
          ),
          const Spacer(),
          AppChip(
            label: 'BETA',
            color: AppColors.goldDark,
            background: AppColors.goldLight,
            icon: Icons.bolt_rounded,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MASCOT BLOCK — floating Professor Nova
// ─────────────────────────────────────────────────────────────────────────────
class _MascotBlock extends StatelessWidget {
  final Animation<double> logoAnim;
  final AnimationController bgFloat;
  const _MascotBlock({required this.logoAnim, required this.bgFloat});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: AnimatedBuilder(
        animation: Listenable.merge([logoAnim, bgFloat]),
        builder: (context, _) {
          final appear = Curves.easeOutBack.transform(logoAnim.value);
          final floatY = math.sin(bgFloat.value * math.pi * 2) * 8;
          return Stack(
            alignment: Alignment.center,
            children: [
              // Glow halo
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.purple400.withValues(alpha: 0.30),
                      AppColors.purple400.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              Transform.scale(
                scale: appear,
                child: Transform.translate(
                  offset: Offset(0, floatY),
                  child: ProfessorNovaWidget(
                    size: 200,
                    enableFloat: true,
                    enableGlow: true,
                    glowColor: AppColors.purple400,
                    animateOnAppear: true,
                    state: NovaState.idle,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HEADLINE + SUBTITLE
// ─────────────────────────────────────────────────────────────────────────────
class _Headline extends StatelessWidget {
  final Animation<double> titleAnim;
  final Animation<double> subAnim;
  const _Headline({required this.titleAnim, required this.subAnim});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FadeTransition(
          opacity: titleAnim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.2),
              end: Offset.zero,
            ).animate(titleAnim),
            child: Column(
              children: [
                ShaderMask(
                  shaderCallback: (rect) =>
                      AppColors.brandGradient.createShader(rect),
                  blendMode: BlendMode.srcIn,
                  child: Text(
                    'Master Your Studies',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.displayXL.copyWith(
                      color: Colors.white,
                      fontSize: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Learn smarter. Compete. Become a master.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.captionBold.copyWith(
                    color: AppColors.purple700,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeTransition(
          opacity: subAnim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.3),
              end: Offset.zero,
            ).animate(subAnim),
            child: Text(
              'Learn faster through quizzes, challenges,\nand smart explanations.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textSecondary,
                height: 1.55,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FEATURES GRID — 4 highlights with check marks
// ─────────────────────────────────────────────────────────────────────────────
class _FeatureGrid extends StatelessWidget {
  final Animation<double> featuresAnim;
  const _FeatureGrid({required this.featuresAnim});

  @override
  Widget build(BuildContext context) {
    final features = <_FeatureItem>[
      _FeatureItem(
        icon: Icons.local_fire_department_rounded,
        color: const Color(0xFFEF4444),
        title: 'Daily Challenges',
      ),
      _FeatureItem(
        icon: Icons.bolt_rounded,
        color: AppColors.gold,
        title: 'XP & Levels',
      ),
      _FeatureItem(
        icon: Icons.emoji_events_rounded,
        color: AppColors.purple700,
        title: 'Friend Competitions',
      ),
      _FeatureItem(
        icon: Icons.calendar_today_rounded,
        color: const Color(0xFF22C55E),
        title: 'Study Streaks',
      ),
    ];

    return FadeTransition(
      opacity: featuresAnim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.25),
          end: Offset.zero,
        ).animate(featuresAnim),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            for (int i = 0; i < features.length; i++)
              _AnimatedFeatureItem(
                item: features[i],
                delay: Duration(milliseconds: 80 * i),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedFeatureItem extends StatefulWidget {
  final _FeatureItem item;
  final Duration delay;
  const _AnimatedFeatureItem({required this.item, required this.delay});

  @override
  State<_AnimatedFeatureItem> createState() => _AnimatedFeatureItemState();
}

class _AnimatedFeatureItemState extends State<_AnimatedFeatureItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(_c.value);
        return Opacity(
          opacity: _c.value,
          child: Transform.scale(scale: t.clamp(0.7, 1.0), child: child),
        );
      },
      child: _FeaturePill(item: widget.item),
    );
  }
}

class _FeatureItem {
  final IconData icon;
  final Color color;
  final String title;
  const _FeatureItem({required this.icon, required this.color, required this.title});
}

class _FeaturePill extends StatelessWidget {
  final _FeatureItem item;
  const _FeaturePill({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.shadowSm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(item.icon, color: item.color, size: 14),
          ),
          const SizedBox(width: 8),
          Text(
            item.title,
            style: AppTextStyles.captionBold.copyWith(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.check_circle_rounded,
              color: AppColors.success, size: 14),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BUTTONS — primary + secondary + tertiary
// ─────────────────────────────────────────────────────────────────────────────
class _ButtonsBlock extends StatelessWidget {
  final Animation<double> buttonsAnim;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;
  const _ButtonsBlock({
    required this.buttonsAnim,
    required this.onPrimary,
    required this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: buttonsAnim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(buttonsAnim),
        child: Column(
          children: [
            // ── Primary CTA: "Get Started" ──
            SizedBox(
              height: 60,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: onPrimary,
                  child: Ink(
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: AppColors.shadowGlow,
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Get Started',
                              style: AppTextStyles.button),
                          const SizedBox(width: 10),
                          const Icon(Icons.arrow_forward_rounded,
                              color: Colors.white, size: 22),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ── Secondary: "Continue as Guest" ──
            SizedBox(
              height: 54,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(27),
                  onTap: onSecondary,
                  child: Ink(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(27),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Center(
                      child: Text(
                        'Continue as Guest',
                        style: AppTextStyles.subheading.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // ── Tertiary: "Already have an account? Sign In" ──
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Already have an account?',
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                AppTextButton(
                  label: 'Sign In',
                  color: AppColors.purple700,
                  onPressed: onPrimary,
                ),
              ],
            ),

            const SizedBox(height: 6),
            Text(
              'Guest progress is not saved',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BACKDROP — soft gradient + animated floating shapes
// ─────────────────────────────────────────────────────────────────────────────
class _BackdropWash extends StatelessWidget {
  const _BackdropWash();
  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFAF5FF),
            Color(0xFFFFFFFF),
            Color(0xFFF7F4FF),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
    );
  }
}

class _FloatingShapes extends StatefulWidget {
  const _FloatingShapes();
  @override
  State<_FloatingShapes> createState() => _FloatingShapesState();
}

class _FloatingShapesState extends State<_FloatingShapes>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          return Stack(
            children: [
              _Blob(
                size: 280,
                color: AppColors.purple200.withValues(alpha: 0.35),
                top: -60 + math.sin(t * 2 * math.pi) * 14,
                left: -70,
              ),
              _Blob(
                size: 220,
                color: AppColors.purple100.withValues(alpha: 0.55),
                top: 120 + math.cos(t * 2 * math.pi) * 10,
                right: -80,
              ),
              _Blob(
                size: 160,
                color: AppColors.purple50.withValues(alpha: 0.9),
                bottom: 80 + math.sin(t * 2 * math.pi + 1) * 8,
                left: 30,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  final double? top;
  final double? left;
  final double? right;
  final double? bottom;
  const _Blob({
    required this.size,
    required this.color,
    this.top,
    this.left,
    this.right,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}