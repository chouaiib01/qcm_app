import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import 'welcome_screen.dart';

class ProfileScreen extends StatelessWidget {
  final Student student;

  const ProfileScreen({super.key, required this.student});

  double _getProgress() {
    final levels = [0, 50, 150, 300, 500];
    if (student.level >= 5) return 1.0;
    final min = levels[student.level - 1];
    final max = levels[student.level];
    return (student.totalPoints - min) / (max - min);
  }

  String _getNextLevelPoints() {
    final levels = [50, 150, 300, 500];
    if (student.level >= 5) return 'Max level reached!';
    return '${levels[student.level - 1]} pts to next level';
  }

  String _getNextLevelName() {
    final names = ['Explorer', 'Scholar', 'Expert', 'Master'];
    if (student.level >= 5) return 'Master';
    return names[student.level - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // ── Top bar ──────────────────────────────
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                    padding: EdgeInsets.zero,
                  ),
                  Text('My Profile', style: AppTheme.subheading),
                ],
              ),
              const SizedBox(height: 28),

              // ── Avatar ───────────────────────────────
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.correct.withOpacity(0.15),
                  border: Border.all(
                      color: AppTheme.correct.withOpacity(0.5), width: 2),
                ),
                child: Center(
                  child: Text(
                    student.initials,
                    style: const TextStyle(
                      color: AppTheme.correct,
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // ── Email ─────────────────────────────────
              Text(
                student.email,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),

              // ── Level badge ───────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.correct.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: AppTheme.correct.withOpacity(0.3)),
                ),
                child: Text(
                  '${student.levelIcon}  Level ${student.level} · ${student.levelName}',
                  style: const TextStyle(
                    color: AppTheme.correct,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ── Level Progress ────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Level Progress',
                            style: AppTheme.subheading.copyWith(fontSize: 14)),
                        Text(
                          _getNextLevelPoints(),
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _getProgress(),
                        minHeight: 8,
                        backgroundColor: AppTheme.cardBorder,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.correct),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${student.totalPoints} pts',
                            style: const TextStyle(
                                color: AppTheme.correct,
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                        Text(
                          student.level < 5
                              ? _getNextLevelName()
                              : '🏆 Master',
                          style: const TextStyle(
                              color: AppTheme.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Stats ─────────────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text('MY STATS', style: AppTheme.label),
              ),
              const SizedBox(height: 12),

              // Row 1: Points & Quizzes
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: '⭐',
                      label: 'Total Points',
                      value: '${student.totalPoints}',
                      color: AppTheme.points,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: '📝',
                      label: 'Quizzes Taken',
                      value: '${student.quizzesTaken}',
                      color: AppTheme.correct,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Row 2: Correct Answers & Accuracy
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: '✓',
                      label: 'Correct Answers',
                      value: '${student.correctAnswers}',
                      color: AppTheme.correct,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: '🎯',
                      label: 'Accuracy',
                      value: student.accuracy,
                      color: AppTheme.bioColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Row 3: Avg Time & Total Questions
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: '⏱️',
                      label: 'Avg Time',
                      value: student.averageTime,
                      color: AppTheme.points,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: '📊',
                      label: 'Total Questions',
                      value: '${student.quizzesTaken * 5}',
                      color: AppTheme.physicsColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Level Roadmap ─────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text('LEVEL ROADMAP', style: AppTheme.label),
              ),
              const SizedBox(height: 12),
              _LevelRoadmap(currentLevel: student.level),
              const SizedBox(height: 28),

              // ── Logout button ─────────────────────────
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await AuthService().logout();
                    if (!context.mounted) return;
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const WelcomeScreen()),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout,
                      color: AppTheme.wrong, size: 18),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(
                      color: AppTheme.wrong,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    side: BorderSide(
                        color: AppTheme.wrong.withOpacity(0.5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Stat Card ─────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Level Roadmap ─────────────────────────────────
class _LevelRoadmap extends StatelessWidget {
  final int currentLevel;
  const _LevelRoadmap({required this.currentLevel});

  @override
  Widget build(BuildContext context) {
    final levels = [
      {'icon': '🌱', 'name': 'Beginner', 'pts': '0 pts'},
      {'icon': '🔍', 'name': 'Explorer', 'pts': '50 pts'},
      {'icon': '📚', 'name': 'Scholar',  'pts': '150 pts'},
      {'icon': '⭐', 'name': 'Expert',   'pts': '300 pts'},
      {'icon': '🏆', 'name': 'Master',   'pts': '500 pts'},
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        children: List.generate(levels.length, (i) {
          final isReached = i + 1 <= currentLevel;
          final isCurrent = i + 1 == currentLevel;
          final level     = levels[i];

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isReached
                        ? AppTheme.correct.withOpacity(0.15)
                        : AppTheme.cardBorder.withOpacity(0.3),
                    border: Border.all(
                      color: isReached
                          ? AppTheme.correct
                          : AppTheme.cardBorder,
                      width: isCurrent ? 2 : 1,
                    ),
                  ),
                  child: Center(
                    child: Text(level['icon']!,
                        style: const TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    level['name']!,
                    style: TextStyle(
                      color: isReached
                          ? AppTheme.textPrimary
                          : AppTheme.textMuted,
                      fontWeight: isCurrent
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  level['pts']!,
                  style: TextStyle(
                    color: isReached
                        ? AppTheme.correct
                        : AppTheme.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (isReached) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle,
                      color: AppTheme.correct, size: 16),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }
}