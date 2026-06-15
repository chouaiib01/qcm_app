import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../models/student.dart';

class LevelBar extends StatelessWidget {
  final Student student;

  const LevelBar({super.key, required this.student});

  // Calculate progress percentage toward next level
  double _getProgress() {
    final levels = [0, 50, 150, 300, 500];
    if (student.level >= 5) return 1.0;
    final min = levels[student.level - 1];
    final max = levels[student.level];
    return (student.totalPoints - min) / (max - min);
  }

  // Get the next level name
  String _getNextLevel() {
    final names = ['Explorer', 'Scholar', 'Expert', 'Master'];
    if (student.level >= 5) return 'Max level!';
    return names[student.level - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        children: [
          // Top row: current level & next level
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${student.levelIcon}  Level ${student.level} · ${student.levelName}',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Text(
                student.level < 5
                    ? '${_getNextLevel()} next'
                    : '🏆 Max level!',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _getProgress(),
              minHeight: 7,
              backgroundColor: AppTheme.cardBorder,
              valueColor: AlwaysStoppedAnimation<Color>(
                student.level >= 5 ? AppTheme.points : AppTheme.correct,
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Points label
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${student.totalPoints} pts',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}