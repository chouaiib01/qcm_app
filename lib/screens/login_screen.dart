import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_text_field.dart';
import '../widgets/professor_nova_widget.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import '../services/firestore_service.dart';
import 'profile_setup_screen.dart';
import 'auth_loading_screen.dart';

/// Login & Register Screen â€” redesigned.
///
/// Hosts:
///   â€¢ Email/Password sign-in & sign-up
///   â€¢ Phone (OTP) sign-in
///   â€¢ Google sign-in
///   â€¢ Professor Nova mascot reacting to input
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController    = TextEditingController();
  final _otpController      = TextEditingController();
  final _authService        = AuthService();

  bool    _isLogin        = true;
  bool    _isLoading      = false;
  String? _errorMessage;

  bool    _showOtpField   = false;
  String? _verificationId;
  int     _authTab        = 0; // 0 = Email, 1 = Phone

  final NovaController _novaController = NovaController();

  late final AnimationController _entryController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _blobController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _entryController,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _slideUp = Tween<Offset>(
    begin: const Offset(0, 0.18),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _entryController,
    curve: Curves.easeOutCubic,
  ));

  @override
  void initState() {
    super.initState();
    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    _blobController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _novaController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final email    = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Please fill in all fields.';
      });
      return;
    }

    final error = _isLogin
        ? await _authService.login(email, password)
        : await _authService.register(email, password);

    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isLoading = false;
        _errorMessage = error;
      });
    } else {
      _goHome();
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final error = await _authService.signInWithGoogle();
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isLoading = false;
        _errorMessage = error;
      });
    } else {
      _goHome();
    }
  }

  Future<void> _sendOtp() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Please enter your phone number.';
      });
      return;
    }

    await _authService.sendOtp(
      phoneNumber: phone,
      onCodeSent: (verificationId) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _verificationId = verificationId;
          _showOtpField = true;
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = error;
        });
      },
    );
  }

  Future<void> _verifyOtp() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final error = await _authService.verifyOtp(
      verificationId: _verificationId!,
      otp: _otpController.text.trim(),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _isLoading = false;
        _errorMessage = error;
      });
    } else {
      _goHome();
    }
  }

  void _goHome() async {
    final userId = _authService.currentUser?.uid;
    if (userId != null) {
      final student = await FirestoreService().getStudent(userId);
      if (!mounted) return;
      if (student == null || !student.isProfileComplete) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => AuthLoadingScreen(
              message: 'Welcome back!',
              destination: const HomeScreen(isGuest: false),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const _BlobBackground(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: FadeTransition(
                opacity: _fade,
                child: SlideTransition(
                  position: _slideUp,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BackButton(
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _VisualHero(controller: _novaController),
                      const SizedBox(height: AppSpacing.xl),
                      _TitleBlock(isLogin: _isLogin),
                      const SizedBox(height: AppSpacing.xl),
                      _GoogleButton(
                        loading: _isLoading,
                        onTap: _signInWithGoogle,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const _OrDivider(),
                      const SizedBox(height: AppSpacing.lg),
                      _AuthTabs(
                        active: _authTab,
                        onChange: (i) => setState(() {
                          _authTab = i;
                          _errorMessage = null;
                        }),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AnimatedSize(
                        duration: AppSpacing.durNormal,
                        curve: Curves.easeOutCubic,
                        child: _authTab == 0
                            ? _EmailForm(
                                email: _emailController,
                                password: _passwordController,
                                isLogin: _isLogin,
                                error: _errorMessage,
                                loading: _isLoading,
                                onSubmit: _submitEmail,
                                onEmailChanged: (text) {
                                  final max = text.isEmpty ? 1 : text.length;
                                  final caret = _emailController.selection.baseOffset;
                                  final pos = (caret < 0 ? text.length : caret) / max;
                                  _novaController.updateTypingProgress(pos, text.length);
                                },
                                onEmailFocus: (focused) {
                                  if (focused) {
                                    final text = _emailController.text;
                                    if (text.isNotEmpty) {
                                      _novaController.updateTypingProgress(
                                        (_emailController.selection.baseOffset
                                                    .clamp(0, text.length)) /
                                                (text.isEmpty ? 1 : text.length),
                                        text.length,
                                      );
                                    } else {
                                      _novaController.setState(NovaState.trackingEmail);
                                    }
                                  } else {
                                    _novaController.setState(NovaState.idle);
                                  }
                                },
                                onPasswordFocus: (focused) {
                                  _novaController.setState(
                                    focused ? NovaState.passwordShy : NovaState.idle,
                                  );
                                },
                                onSwitchMode: () => setState(() {
                                  _isLogin = !_isLogin;
                                  _errorMessage = null;
                                }),
                              )
                            : _PhoneForm(
                                phone: _phoneController,
                                otp: _otpController,
                                showOtp: _showOtpField,
                                error: _errorMessage,
                                loading: _isLoading,
                                onSend: _sendOtp,
                                onVerify: _verifyOtp,
                                onPhoneChanged: (text) {
                                  final max = text.isEmpty ? 1 : text.length;
                                  final caret = _phoneController.selection.baseOffset;
                                  final pos = (caret < 0 ? text.length : caret) / max;
                                  _novaController.updateTypingProgress(pos, text.length);
                                },
                                onPhoneFocus: (focused) {
                                  if (focused) {
                                    final text = _phoneController.text;
                                    if (text.isNotEmpty) {
                                      _novaController.updateTypingProgress(
                                        (_phoneController.selection.baseOffset
                                                    .clamp(0, text.length)) /
                                                (text.isEmpty ? 1 : text.length),
                                        text.length,
                                      );
                                    } else {
                                      _novaController.setState(NovaState.trackingEmail);
                                    }
                                  } else {
                                    _novaController.setState(NovaState.idle);
                                  }
                                },
                                onOtpFocus: (focused) {
                                  _novaController.setState(
                                    focused ? NovaState.passwordShy : NovaState.idle,
                                  );
                                },
                                onChangePhone: () => setState(() {
                                  _showOtpField = false;
                                  _otpController.clear();
                                  _novaController.setState(NovaState.idle);
                                  _errorMessage = null;
                                }),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Center(
                        child: _AuthSwitchRow(
                          isLogin: _isLogin,
                          onTap: _authTab == 0
                              ? () => setState(() {
                                    _isLogin = !_isLogin;
                                    _errorMessage = null;
                                  })
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  FLOATING BLOB BACKGROUND
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _BlobBackground extends StatelessWidget {
  const _BlobBackground();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                top: -80,
                right: -60,
                child: _AnimatedBlob(
                  color: AppColors.purple200,
                  size: 240,
                  duration: const Duration(seconds: 9),
                ),
              ),
              Positioned(
                top: 200,
                left: -90,
                child: _AnimatedBlob(
                  color: AppColors.purple100,
                  size: 200,
                  duration: const Duration(seconds: 11),
                  reverse: true,
                ),
              ),
              Positioned(
                bottom: -60,
                right: -40,
                child: _AnimatedBlob(
                  color: AppColors.purple300.withValues(alpha: 0.4),
                  size: 220,
                  duration: const Duration(seconds: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedBlob extends StatefulWidget {
  final Color color;
  final double size;
  final Duration duration;
  final bool reverse;

  const _AnimatedBlob({
    required this.color,
    required this.size,
    required this.duration,
    this.reverse = false,
  });

  @override
  State<_AnimatedBlob> createState() => _AnimatedBlobState();
}

class _AnimatedBlobState extends State<_AnimatedBlob>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat(reverse: true);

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
        final t = _c.value;
        final dx = math.sin(t * math.pi * 2) * 14;
        final dy = math.cos(t * math.pi * 2) * 10;
        return Transform.translate(
          offset: Offset(widget.reverse ? -dx : dx, dy),
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [widget.color, widget.color.withValues(alpha: 0)],
              ),
            ),
          ),
        );
      },
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  BACK BUTTON
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _BackButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _BackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(
            Icons.arrow_back_ios_rounded,
            size: 16,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  VISUAL HERO (Mascot panel)
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _VisualHero extends StatelessWidget {
  final NovaController controller;
  const _VisualHero({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        height: 180,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.brandGradientSoft,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.purple600.withValues(alpha: 0.18),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                    spreadRadius: -8,
                  ),
                ],
              ),
            ),
            ProfessorNovaWidget(
              size: 170,
              controller: controller,
              glowColor: AppColors.purple600,
              enableFloat: true,
              enableGlow: false,
              animateOnAppear: false,
            ),
          ],
        ),
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  TITLE BLOCK
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _TitleBlock extends StatelessWidget {
  final bool isLogin;
  const _TitleBlock({required this.isLogin});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isLogin ? 'Welcome Back' : 'Create Account',
          style: AppTextStyles.displayLarge.copyWith(fontSize: 32, height: 1.1),
        ),
        const SizedBox(height: 8),
        Text(
          isLogin
              ? 'Sign in to continue your learning journey.'
              : 'Join us and start your learning journey today.',
          style: AppTextStyles.bodyLarge.copyWith(fontSize: 14, height: 1.5),
        ),
      ],
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  GOOGLE BUTTON
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _GoogleButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onTap;

  const _GoogleButton({required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          onTap: loading ? null : onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.shadowSm,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.purple50,
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      'G',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: AppColors.purple700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Continue with Google',
                    style: AppTextStyles.subheading.copyWith(fontSize: 15),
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

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  DIVIDER WITH "OR"
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'OR CONTINUE WITH',
            style: AppTextStyles.label.copyWith(
              color: AppColors.textMuted,
              fontSize: 11,
              letterSpacing: 1.5,
            ),
          ),
        ),
        const Expanded(child: Divider(color: AppColors.border, height: 1)),
      ],
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  AUTH TABS
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _AuthTabs extends StatelessWidget {
  final int active;
  final ValueChanged<int> onChange;
  const _AuthTabs({required this.active, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        children: [
          _TabBtn(
            label: 'Email',
            icon: Icons.email_outlined,
            active: active == 0,
            onTap: () => onChange(0),
          ),
          _TabBtn(
            label: 'Phone',
            icon: Icons.phone_outlined,
            active: active == 1,
            onTap: () => onChange(1),
          ),
        ],
      ),
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _TabBtn({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedContainer(
        duration: AppSpacing.durNormal,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: active ? AppColors.brandGradient : null,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppColors.purple600.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: active ? Colors.white : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: AppTextStyles.subheading.copyWith(
                      fontSize: 13,
                      color: active ? Colors.white : AppColors.textSecondary,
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

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  ERROR BANNER
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      margin: const EdgeInsets.only(top: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  EMAIL FORM
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _EmailForm extends StatelessWidget {
  final TextEditingController email;
  final TextEditingController password;
  final bool isLogin;
  final String? error;
  final bool loading;
  final VoidCallback onSubmit;
  final ValueChanged<String>? onEmailChanged;
  final ValueChanged<bool>? onEmailFocus;
  final ValueChanged<bool>? onPasswordFocus;
  final VoidCallback onSwitchMode;

  const _EmailForm({
    required this.email,
    required this.password,
    required this.isLogin,
    required this.error,
    required this.loading,
    required this.onSubmit,
    required this.onEmailChanged,
    required this.onEmailFocus,
    required this.onPasswordFocus,
    required this.onSwitchMode,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumTextField(
          controller: email,
          hint: 'you@example.com',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          onFocusChange: onEmailFocus,
          onChanged: onEmailChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumTextField(
          controller: password,
          hint: 'Your password',
          icon: Icons.lock_outline_rounded,
          isPassword: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          onFocusChange: onPasswordFocus,
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Password reset flow coming soon'),
                ),
              );
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Forgot Password?',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.purple700,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (error != null) _ErrorBanner(message: error!),
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          label: isLogin ? 'Login' : 'Create Account',
          icon: isLogin
              ? Icons.login_rounded
              : Icons.person_add_rounded,
          loading: loading,
          onPressed: onSubmit,
        ),
      ],
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  PHONE FORM
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _PhoneForm extends StatelessWidget {
  final TextEditingController phone;
  final TextEditingController otp;
  final bool showOtp;
  final String? error;
  final bool loading;
  final VoidCallback onSend;
  final VoidCallback onVerify;
  final ValueChanged<String>? onPhoneChanged;
  final ValueChanged<bool>? onPhoneFocus;
  final ValueChanged<bool>? onOtpFocus;
  final VoidCallback onChangePhone;

  const _PhoneForm({
    required this.phone,
    required this.otp,
    required this.showOtp,
    required this.error,
    required this.loading,
    required this.onSend,
    required this.onVerify,
    required this.onPhoneFocus,
    required this.onPhoneChanged,
    required this.onOtpFocus,
    required this.onChangePhone,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumTextField(
          controller: phone,
          hint: '+216 XX XXX XXX',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          enabled: !showOtp,
          onFocusChange: onPhoneFocus,
          onChanged: onPhoneChanged,
        ),
        AnimatedSize(
          duration: AppSpacing.durNormal,
          curve: Curves.easeOutCubic,
          child: showOtp
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: PremiumTextField(
                    controller: otp,
                    hint: '6-digit code',
                    icon: Icons.pin_outlined,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => onVerify(),
                    onFocusChange: onOtpFocus,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        if (showOtp) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onChangePhone,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Change phone number',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.purple700,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
        if (error != null) _ErrorBanner(message: error!),
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          label: showOtp ? 'Verify Code' : 'Send Code',
          icon: showOtp
              ? Icons.verified_rounded
              : Icons.message_rounded,
          loading: loading,
          onPressed: showOtp ? onVerify : onSend,
        ),
      ],
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  BOTTOM AUTH SWITCH ROW
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _AuthSwitchRow extends StatelessWidget {
  final bool isLogin;
  final VoidCallback? onTap;

  const _AuthSwitchRow({required this.isLogin, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          isLogin
              ? "Don't have an account? "
              : 'Already have an account? ',
          style: AppTextStyles.body,
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            isLogin ? 'Sign Up' : 'Login',
            style: AppTextStyles.bodyBold.copyWith(
              color: AppColors.purple700,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}
