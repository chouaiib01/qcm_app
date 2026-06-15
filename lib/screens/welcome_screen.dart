import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import 'login_screen.dart';
import 'home_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // ── Logo & App Name ───────────────────────
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.correct.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppTheme.correct.withOpacity(0.4), width: 1.5),
                ),
                child: const Center(
                  child: Text('📚', style: TextStyle(fontSize: 36)),
                ),
              ),
              const SizedBox(height: 24),

              Text('QuizLearn', style: AppTheme.heading.copyWith(fontSize: 32)),
              const SizedBox(height: 12),

              Text(
                'Master your subjects one question\nat a time. Learn, earn points,\nand level up your knowledge.',
                textAlign: TextAlign.center,
                style: AppTheme.body.copyWith(
                  fontSize: 15, height: 1.7,
                  color: AppTheme.textSecondary,
                ),
              ),

              const Spacer(flex: 2),

              // ── Feature pills ────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _FeaturePill(icon: '🎯', label: 'QCM Quizzes'),
                  const SizedBox(width: 10),
                  _FeaturePill(icon: '⭐', label: 'Points & Levels'),
                  const SizedBox(width: 10),
                  _FeaturePill(icon: '💡', label: 'Explanations'),
                ],
              ),

              const Spacer(flex: 3),

              // ── Login button ─────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.correct,
                    foregroundColor: AppTheme.background,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Login / Register',
                    style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // ── Guest button ─────────────────────────
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const HomeScreen(isGuest: true)),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    side: const BorderSide(color: AppTheme.cardBorder),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Continue as Guest',
                    style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              Text(
                'Guest progress is not saved',
                style: TextStyle(
                  color: AppTheme.textMuted, fontSize: 12),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final String icon;
  final String label;
  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          Text(label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}