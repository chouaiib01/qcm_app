import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../models/subject.dart';

class SubjectCard extends StatelessWidget {
  final Subject subject;
  final int questionCount;
  final VoidCallback onTap;

  const SubjectCard({
    super.key,
    required this.subject,
    required this.questionCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: subject.color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: subject.color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Emoji icon
            Text(subject.emoji, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 10),

            // Subject name
            Text(
              subject.name,
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),

            // Question count
            Text(
              '$questionCount questions',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),

            // Start button
            Row(
              children: [
                Text(
                  'Start',
                  style: TextStyle(
                    color: subject.color,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward, color: subject.color, size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }
}