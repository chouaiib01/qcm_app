import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../models/subject.dart';
import '../models/question.dart';
import '../models/student.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class ResultsScreen extends StatelessWidget {
  final Subject subject;
  final List<Question> questions;
  final List<bool> results;
  final List<int> timesUsed;
  final int pointsEarned;
  final Student student;
  final bool isGuest;

  const ResultsScreen({
    super.key,
    required this.subject,
    required this.questions,
    required this.results,
    required this.timesUsed,
    required this.pointsEarned,
    required this.student,
    required this.isGuest,
  });

  String get _trophy {
    final pct = results.where((r) => r).length / results.length;
    if (pct == 1.0) return '🏆';
    if (pct >= 0.6) return '⭐';
    return '💪';
  }

  String get _message {
    final pct = results.where((r) => r).length / results.length;
    if (pct == 1.0) return 'Perfect Score!';
    if (pct >= 0.8) return 'Excellent Work!';
    if (pct >= 0.6) return 'Well Done!';
    return 'Keep Practicing!';
  }

  // Average time across all questions
  String get _avgTime {
    if (timesUsed.isEmpty) return '0s';
    final avg = (timesUsed.reduce((a, b) => a + b) / timesUsed.length).round();
    return '${avg}s';
  }

  // Fastest answer
  String get _fastestTime {
    if (timesUsed.isEmpty) return '0s';
    return '${timesUsed.reduce((a, b) => a < b ? a : b)}s';
  }

  @override
  Widget build(BuildContext context) {
    final score = results.where((r) => r).length;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // ── Score hero ──────────────────────────
              Text(_trophy, style: const TextStyle(fontSize: 56)),
              const SizedBox(height: 12),
              Text(_message, style: AppTheme.heading),
              const SizedBox(height: 8),
              Text(
                '$score / ${results.length}',
                style: TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w700,
                  color: subject.color,
                  height: 1,
                ),
              ),
              const SizedBox(height: 10),

              // Points message
              isGuest
                  ? Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.correct.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppTheme.correct.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.info_outline,
                              color: AppTheme.correct, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'Login to save your +$pointsEarned pts',
                            style: const TextStyle(
                              color: AppTheme.correct,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Text(
                      '+$pointsEarned pts earned',
                      style: const TextStyle(
                        color: AppTheme.points,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),

              const SizedBox(height: 24),

              // ── Time Stats ──────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      icon: '⏱️',
                      label: 'Avg Time',
                      value: _avgTime,
                      color: AppTheme.points,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      icon: '⚡',
                      label: 'Fastest',
                      value: _fastestTime,
                      color: AppTheme.correct,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatBox(
                      icon: '🎯',
                      label: 'Correct',
                      value: '$score/${results.length}',
                      color: subject.color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Question review ─────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text('QUESTION REVIEW', style: AppTheme.label),
              ),
              const SizedBox(height: 14),

              ...List.generate(questions.length, (i) {
                final q         = questions[i];
                final isCorrect = results[i];
                final timeUsed  = timesUsed.length > i ? timesUsed[i] : 0;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isCorrect
                          ? AppTheme.correct.withOpacity(0.4)
                          : AppTheme.wrong.withOpacity(0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Question + time badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isCorrect
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: isCorrect
                                ? AppTheme.correct
                                : AppTheme.wrong,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              q.text,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          // Time badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.cardBorder.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined,
                                    color: AppTheme.textMuted, size: 11),
                                const SizedBox(width: 3),
                                Text(
                                  '${timeUsed}s',
                                  style: const TextStyle(
                                    color: AppTheme.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        q.explanation,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 20),

              // ── Buttons ─────────────────────────────
              if (isGuest)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const LoginScreen()),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.correct,
                        side: const BorderSide(color: AppTheme.correct),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Login to Save Progress',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ),
                ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => HomeScreen(isGuest: isGuest)),
                    (_) => false,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: subject.color,
                    foregroundColor: AppTheme.background,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Back to Home',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Stat Box Widget ───────────────────────────────
class _StatBox extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}