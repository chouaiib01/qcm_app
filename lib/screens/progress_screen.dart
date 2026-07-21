import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/student.dart';
import '../models/subject.dart';
import '../services/firestore_service.dart';
// ignore: implementation_imports
export '../models/student.dart' show SubjectProgress;
class ProgressScreen extends StatefulWidget {
  final Student student;
  final List<Subject> subjects;

  const ProgressScreen({
    super.key,
    required this.student,
    required this.subjects,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _firestoreService = FirestoreService();
  List<Subject> _subjects = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    if (widget.subjects.isNotEmpty) {
      setState(() {
        _subjects = widget.subjects;
        _isLoading = false;
      });
      return;
    }
    try {
      final subjects = await _firestoreService.getSubjects();
      if (!mounted) return;
      setState(() {
        _subjects = subjects;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _subjects = [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top bar ────────────────────────────────
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                    padding: EdgeInsets.zero,
                  ),
                  Text('My Progress', style: AppTheme.subheading),
                ],
              ),
              const SizedBox(height: 24),

              // ── Overall summary ──────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.correct.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppTheme.correct.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _SummaryItem(
                      value: '${student.quizzesTaken}',
                      label: 'Total Quizzes',
                      color: AppTheme.correct,
                    ),
                    Container(
                        width: 1, height: 40,
                        color: AppTheme.cardBorder),
                    _SummaryItem(
                      value: student.accuracy,
                      label: 'Overall Accuracy',
                      color: AppTheme.points,
                    ),
                    Container(
                        width: 1, height: 40,
                        color: AppTheme.cardBorder),
                    _SummaryItem(
                      value: '${student.totalPoints}',
                      label: 'Total Points',
                      color: AppTheme.bioColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── Per subject ────────────────────────────────
              Text('PROGRESS BY SUBJECT', style: AppTheme.label),
              const SizedBox(height: 14),

              if (_isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                      color: AppColors.purple600,
                    ),
                  ),
                )
              else if (_subjects.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.warningLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.warning.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.book_outlined,
                          color: AppTheme.warning, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No subjects available. Complete some quizzes to see progress!',
                          style: TextStyle(
                            color: AppTheme.warning,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._subjects.map((subject) {
                  final progress =
                      student.subjectProgress[subject.id];
                  return _SubjectProgressCard(
                    subject:  subject,
                    progress: progress,
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

// â”€â”€ Summary Item â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _SummaryItem extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _SummaryItem({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 11,
            ),
            textAlign: TextAlign.center),
      ],
    );
  }
}

// â”€â”€ Subject Progress Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _SubjectProgressCard extends StatelessWidget {
  final Subject subject;
  final SubjectProgress? progress;

  const _SubjectProgressCard({
    required this.subject,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final hasProgress  = progress != null && progress!.quizzesTaken > 0;
    final bestScore    = progress?.bestScore ?? 0;
    final totalQ       = 5;
    final barValue     = hasProgress ? bestScore / totalQ : 0.0;
    final quizzesTaken = progress?.quizzesTaken ?? 0;
    final accuracy     = progress?.accuracy ?? '0%';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasProgress
              ? subject.color.withValues(alpha: 0.3)
              : AppTheme.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // â”€â”€ Subject name â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Row(
            children: [
              Text(subject.emoji,
                  style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  subject.name,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              if (!hasProgress)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBorder.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text('Not started',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      )),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // â”€â”€ Progress bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Best Score',
                  style: TextStyle(
                      color: AppTheme.textMuted, fontSize: 12)),
              Text(
                hasProgress ? '$bestScore / $totalQ' : 'â€” / $totalQ',
                style: TextStyle(
                  color: subject.color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: barValue,
              minHeight: 8,
              backgroundColor: AppTheme.cardBorder,
              valueColor:
                  AlwaysStoppedAnimation<Color>(subject.color),
            ),
          ),
          const SizedBox(height: 14),

          if (hasProgress) ...[
            // â”€â”€ Mini stats â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Row(
              children: [
                _MiniStat(
                  icon:  Icons.quiz_outlined,
                  label: 'Quizzes',
                  value: '$quizzesTaken',
                  color: subject.color,
                ),
                const SizedBox(width: 10),
                _MiniStat(
                  icon:  Icons.gps_fixed,
                  label: 'Accuracy',
                  value: accuracy,
                  color: AppTheme.points,
                ),
                const SizedBox(width: 10),
                _MiniStat(
                  icon:  Icons.timer_outlined,
                  label: 'Avg Time',
                  value: progress!.quizzesTaken > 0
                      ? '${(progress!.totalTimeUsed / (progress!.quizzesTaken * totalQ)).round()}s'
                      : '0s',
                  color: AppTheme.correct,
                ),
              ],
            ),
          ] else ...[
            Text(
              'Take a quiz to start tracking your progress!',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// â”€â”€ Mini Stat â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                )),
            Text(label,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 10,
                )),
          ],
        ),
      ),
    );
  }
}
