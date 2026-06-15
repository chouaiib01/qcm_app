import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import '../services/firestore_service.dart';
import 'profile_setup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController    = TextEditingController();
  final _otpController      = TextEditingController();
  final _authService        = AuthService();

  bool    _isLogin        = true;
  bool    _isLoading      = false;
  String? _errorMessage;

  // Phone auth state
  bool    _showOtpField   = false;
  String? _verificationId;

  // Which tab: 0=Email, 1=Phone
  int _authTab = 0;

  // ─── Email/Password Submit ────────────────────────
  Future<void> _submitEmail() async {
    setState(() { _isLoading = true; _errorMessage = null; });

    final email    = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      setState(() { _isLoading = false;
        _errorMessage = 'Please fill in all fields.'; });
      return;
    }

    final error = _isLogin
        ? await _authService.login(email, password)
        : await _authService.register(email, password);

    if (!mounted) return;
    if (error != null) {
      setState(() { _isLoading = false; _errorMessage = error; });
    } else {
      _goHome();
    }
  }

  // ─── Google Sign In ───────────────────────────────
  Future<void> _signInWithGoogle() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    final error = await _authService.signInWithGoogle();
    if (!mounted) return;
    if (error != null) {
      setState(() { _isLoading = false; _errorMessage = error; });
    } else {
      _goHome();
    }
  }

  // ─── Phone: Send OTP ──────────────────────────────
  Future<void> _sendOtp() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() { _isLoading = false;
        _errorMessage = 'Please enter your phone number.'; });
      return;
    }

    await _authService.sendOtp(
      phoneNumber: phone,
      onCodeSent: (verificationId) {
        setState(() {
          _isLoading      = false;
          _verificationId = verificationId;
          _showOtpField   = true;
        });
      },
      onError: (error) {
        setState(() { _isLoading = false; _errorMessage = error; });
      },
    );
  }

  // ─── Phone: Verify OTP ────────────────────────────
  Future<void> _verifyOtp() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    final error = await _authService.verifyOtp(
      verificationId: _verificationId!,
      otp: _otpController.text.trim(),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() { _isLoading = false; _errorMessage = error; });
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
        MaterialPageRoute(
            builder: (_) => const ProfileSetupScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => const HomeScreen(isGuest: false)),
      );
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios,
                  color: AppTheme.textMuted, size: 18),
                padding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),

              Text('Welcome back! 👋', style: AppTheme.heading),
              const SizedBox(height: 6),
              Text('Sign in to save your progress',
                style: AppTheme.body),
              const SizedBox(height: 28),

              // ── Google button ─────────────────────────
              _SocialButton(
                icon: '🌐',
                label: 'Continue with Google',
                onTap: _isLoading ? null : _signInWithGoogle,
              ),
              const SizedBox(height: 12),

              // ── Divider ───────────────────────────────
              Row(children: [
                const Expanded(child: Divider(color: AppTheme.cardBorder)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or', style: AppTheme.body.copyWith(fontSize: 13)),
                ),
                const Expanded(child: Divider(color: AppTheme.cardBorder)),
              ]),
              const SizedBox(height: 12),

              // ── Auth method tabs ──────────────────────
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(children: [
                  _TabBtn(label: '✉️  Email',
                    active: _authTab == 0,
                    onTap: () => setState(() { _authTab = 0; _errorMessage = null; })),
                  _TabBtn(label: '📱  Phone',
                    active: _authTab == 1,
                    onTap: () => setState(() { _authTab = 1; _errorMessage = null; })),
                ]),
              ),
              const SizedBox(height: 20),

              // ── Email tab ─────────────────────────────
              if (_authTab == 0) ...[
                _buildLabel('EMAIL'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _emailController,
                  hint: 'student@example.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                _buildLabel('PASSWORD'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _passwordController,
                  hint: '••••••••',
                  icon: Icons.lock_outline,
                  isPassword: true,
                ),
                const SizedBox(height: 24),
                _buildErrorBox(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submitEmail,
                    style: _btnStyle(),
                    child: _isLoading
                        ? _loader()
                        : Text(_isLogin ? 'Log In' : 'Create Account',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _isLogin = !_isLogin; _errorMessage = null; }),
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          color: AppTheme.textMuted, fontSize: 14),
                        children: [
                          TextSpan(text: _isLogin
                            ? "Don't have an account? "
                            : 'Already have an account? '),
                          TextSpan(
                            text: _isLogin ? 'Register' : 'Log In',
                            style: const TextStyle(
                              color: AppTheme.correct,
                              fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],

              // ── Phone tab ─────────────────────────────
              if (_authTab == 1) ...[
                _buildLabel('PHONE NUMBER'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _phoneController,
                  hint: '+216 XX XXX XXX',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  enabled: !_showOtpField,
                ),

                if (_showOtpField) ...[
                  const SizedBox(height: 16),
                  _buildLabel('VERIFICATION CODE'),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _otpController,
                    hint: '6-digit code',
                    icon: Icons.pin_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ],

                const SizedBox(height: 24),
                _buildErrorBox(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null
                      : (_showOtpField ? _verifyOtp : _sendOtp),
                    style: _btnStyle(),
                    child: _isLoading
                        ? _loader()
                        : Text(
                            _showOtpField ? 'Verify Code' : 'Send Code',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),

                if (_showOtpField) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _showOtpField = false;
                        _otpController.clear();
                        _errorMessage = null;
                      }),
                      child: const Text('Change phone number',
                        style: TextStyle(
                          color: AppTheme.correct,
                          fontWeight: FontWeight.w600,
                          fontSize: 13)),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────

  Widget _buildLabel(String text) => Text(text, style: AppTheme.label);

  Widget _buildErrorBox() {
    if (_errorMessage == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.wrong.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.wrong.withOpacity(0.4)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline, color: AppTheme.wrong, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(_errorMessage!,
            style: const TextStyle(color: AppTheme.wrong, fontSize: 13))),
        ]),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      enabled: enabled,
      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.textMuted),
        prefixIcon: Icon(icon, color: AppTheme.textMuted, size: 20),
        filled: true,
        fillColor: AppTheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.cardBorder)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.cardBorder)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppTheme.correct, width: 1.5)),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppTheme.cardBorder.withOpacity(0.4))),
      ),
    );
  }

  ButtonStyle _btnStyle() => ElevatedButton.styleFrom(
    backgroundColor: AppTheme.correct,
    foregroundColor: AppTheme.background,
    padding: const EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12)),
  );

  Widget _loader() => const SizedBox(height: 20, width: 20,
    child: CircularProgressIndicator(
      strokeWidth: 2, color: AppTheme.background));
}

// ── Social Button ─────────────────────────────────

class _SocialButton extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback? onTap;
  const _SocialButton(
    {required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Text(label,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

// ── Tab Button ────────────────────────────────────

class _TabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabBtn(
    {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? AppTheme.correct.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? AppTheme.correct : AppTheme.textMuted,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13)),
        ),
      ),
    );
  }
}