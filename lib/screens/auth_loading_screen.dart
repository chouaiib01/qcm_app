import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/professor_nova_widget.dart';

/// Shown briefly after a successful login/sign-in to give the user a
/// smooth, friendly transition into the home screen.
class AuthLoadingScreen extends StatefulWidget {
  /// Where to navigate after the animation completes.
  final Widget destination;
  final String message;
  final Duration duration;

  const AuthLoadingScreen({
    super.key,
    required this.destination,
    this.message = 'Signing you inâ€¦',
    this.duration = const Duration(milliseconds: 800),
  });

  @override
  State<AuthLoadingScreen> createState() => _AuthLoadingScreenState();
}

class _AuthLoadingScreenState extends State<AuthLoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();

  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  late final AnimationController _text = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _entry,
    curve: Curves.easeOut,
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted) _text.forward();
    });
    Future.delayed(widget.duration, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, __, ___) => widget.destination,
          transitionsBuilder: (_, anim, __, child) {
            return FadeTransition(
              opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
              child: child,
            );
          },
        ),
      );
    });
  }

  @override
  void dispose() {
    _entry.dispose();
    _ring.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          // Soft gradient backdrop
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppTheme.brandGradientSoft),
          ),
          // Floating blob accents
          const Positioned(
            top: -80,
            right: -60,
            child: _Blob(size: 200, color: AppTheme.purple200),
          ),
          const Positioned(
            bottom: -60,
            left: -50,
            child: _Blob(size: 180, color: AppTheme.purple100),
          ),
          SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fade,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 200,
                      height: 200,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Rotating gradient ring
                          AnimatedBuilder(
                            animation: _ring,
                            builder: (context, _) => Transform.rotate(
                              angle: _ring.value * 6.283,
                              child: Container(
                                width: 180,
                                height: 180,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: SweepGradient(
                                    colors: [
                                      AppTheme.purple600.withValues(alpha: 0),
                                      AppTheme.purple600,
                                      AppTheme.purple800,
                                      AppTheme.purple600.withValues(alpha: 0),
                                    ],
                                    stops: const [0.0, 0.4, 0.7, 1.0],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Inner white circle + mascot
                          Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.purple600.withValues(alpha: 0.25),
                                  blurRadius: 30,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: ProfessorNovaWidget(
                                size: 110,
                                state: NovaState.happy,
                                glowColor: AppTheme.purple600,
                                enableFloat: true,
                                enableGlow: false,
                                animateOnAppear: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTheme.space5),
                    FadeTransition(
                      opacity: _text,
                      child: Text(
                        widget.message,
                        style: AppTheme.heading.copyWith(fontSize: 18),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space3),
                    FadeTransition(
                      opacity: _text,
                      child: const _Dots(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatefulWidget {
  const _Dots();
  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = ((_c.value + i * 0.18) % 1.0);
            final scale = 0.7 + (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0) * 0.6;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.purple600.withValues(alpha: 0.4 + 0.6 * scale),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
