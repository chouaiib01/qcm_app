import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/subject.dart';
import '../models/student.dart';
import '../widgets/professor_nova_widget.dart';

/// Shown after every batch of 10 questions.
/// Displays batch results and overall subject progress.
class BatchResultsScreen extends StatelessWidget {
  final Subject subject;
  final int batchScore;
  final int batchCorrect;
  final int batchWrong;
  final int batchTotal;
  final int pointsEarned;
  final int totalCompleted;
  final int totalQuestions;
  final int remainingQuestions;
  final Student student;
  final bool isGuest;

  const BatchResultsScreen({
    super.key,
    required this.subject,
    required this.batchScore,
    required this.batchCorrect,
    required this.batchWrong,
    required this.batchTotal,
    required this.pointsEarned,
    required this.totalCompleted,
    required this.totalQuestions,
    required this.remainingQuestions,
    required this.student,
    required this.isGuest,
  });

  double get _batchPct =>
      batchTotal == 0 ? 0.0 : batchScore / batchTotal;

  double get _overallPct =>
      totalQuestions == 0 ? 0.0 : totalCompleted / totalQuestions;

  String get _message {
    if (_batchPct == 1.0) return 'Perfect Batch!';
    if (_batchPct >= 0.8) return 'Great Work!';
    if (_batchPct >= 0.6) return 'Well Done!';
    return 'Keep Going!';
  }

  @override
  Widget build(BuildContext context) {
    final isComplete = remainingQuestions == 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            children: [
              // ── Header ──────────────────────────────────
              Align(
                alignment: Alignment.centerRight,
                child: _CircleIconButton(
                  icon: Icons.close_rounded,
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ),

              const SizedBox(height: 8),

              // ── Nova mascot ─────────────────────────────
              ProfessorNovaWidget(
                size: 140,
                state: _batchPct >= 0.7 ? NovaState.celebrate : NovaState.happy,
                glowColor: AppColors.purple600,
                enableFloat: true,
                enableGlow: false,
                animateOnAppear: true,
              ),

              const SizedBox(height: 16),

              Text(
                _message,
                style: AppTextStyles.h2.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 4),
              Text(
                'Batch Complete',
                style: AppTextStyles.caption,
              ),

              const SizedBox(height: 24),

              // ── Batch Score Card ────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.headerGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppColors.shadowLg,
                ),
                child: Column(
                  children: [
                    Text(
                      '${(batchScore / batchTotal * 100).round()}%',
                      style: AppTextStyles.displayMedium.copyWith(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$batchScore / $batchTotal correct',
                      style: AppTextStyles.h2.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _MiniPill(
                          icon: Icons.check_rounded,
                          label: 'Correct',
                          value: '$batchCorrect',
                          color: AppColors.success,
                        ),
                        _MiniPill(
                          icon: Icons.close_rounded,
                          label: 'Wrong',
                          value: '$batchWrong',
                          color: AppColors.error,
                        ),
                        if (!isGuest)
                          _MiniPill(
                            icon: Icons.stars_rounded,
                            label: 'XP',
                            value: '+$pointsEarned',
                            color: AppColors.goldDark,
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Overall Progress Card ───────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppColors.shadowSm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(subject.emoji, style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 8),
                        Text(
                          '${subject.name} Progress',
                          style: AppTextStyles.subheading,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Progress bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _overallPct,
                        backgroundColor: AppColors.surfaceAlt,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.purple600,
                        ),
                        minHeight: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${(_overallPct * 100).round()}%',
                          style: AppTextStyles.subheading.copyWith(
                            color: AppColors.purple600,
                          ),
                        ),
                        Text(
                          '$totalCompleted / $totalQuestions',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: _StatLine(
                            label: 'Completed',
                            value: '$totalCompleted',
                          ),
                        ),
                        Expanded(
                          child: _StatLine(
                            label: isComplete ? 'Done!' : 'Remaining',
                            value: isComplete ? '🎉' : '$remainingQuestions',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Action Buttons ──────────────────────────
              AppPrimaryButton(
                label: isComplete ? 'View Full Results' : 'Continue Learning',
                icon: isComplete ? Icons.assessment_rounded : Icons.play_arrow_rounded,
                onPressed: () {
                  if (isComplete) {
                    Navigator.of(context).pop(false);
                  } else {
                    Navigator.of(context).pop(true);
                  }
                },
              ),

              const SizedBox(height: 12),

              AppSecondaryButton(
                label: 'Leave',
                icon: Icons.exit_to_app_rounded,
                onPressed: () => Navigator.of(context).pop(false),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MiniPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.subheading.copyWith(
            color: Colors.white,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _StatLine extends StatelessWidget {
  final String label;
  final String value;

  const _StatLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(value, style: AppTextStyles.subheading),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}
