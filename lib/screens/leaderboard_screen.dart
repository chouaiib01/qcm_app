import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';
import 'profile_screen.dart';

class LeaderboardScreen extends StatefulWidget {
  final Student? currentStudent;
  const LeaderboardScreen({super.key, this.currentStudent});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final _firestoreService = FirestoreService();
  List<Student> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final students = await _firestoreService.getLeaderboard();
      if (!mounted) return;
      setState(() {
        _students = students;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  bool _isCurrentUser(Student s) =>
      widget.currentStudent != null && s.id == widget.currentStudent!.id;

  @override
  Widget build(BuildContext context) {
    final top3 = _students.take(3).toList();
    final rest = _students.skip(3).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('Leaderboard', style: AppTextStyles.h2),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            color: AppColors.textPrimary,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.purple600),
            )
          : _students.isEmpty
              ? _emptyState()
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.purple600,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      if (top3.length >= 2)
                        _TopThreePodium(
                          students: top3,
                          isCurrent: _isCurrentUser,
                        )
                      else if (top3.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              'Need at least 3 players for the podium!',
                              style: AppTextStyles.bodyLarge,
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.xl),
                      if (rest.isNotEmpty) ...[
                        Padding(
                          padding:
                              const EdgeInsets.only(left: 4, bottom: 12),
                          child:
                              Text('OTHERS', style: AppTextStyles.label),
                        ),
                        ...List.generate(rest.length, (i) {
                          final s = rest[i];
                          return _RankTile(
                            rank: i + 4,
                            student: s,
                            isCurrent: _isCurrentUser(s),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('ðŸ†', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text('No rankings yet', style: AppTextStyles.h2),
            const SizedBox(height: 8),
            Text(
              'Complete quizzes to climb the leaderboard!',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  PODIUM â€” gold / silver / bronze with premium glow
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _TopThreePodium extends StatelessWidget {
  final List<Student> students;
  final bool Function(Student) isCurrent;

  const _TopThreePodium({required this.students, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    final first = students.isNotEmpty ? students[0] : null;
    final second = students.length > 1 ? students[1] : null;
    final third = students.length > 2 ? students[2] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 18),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        boxShadow: AppColors.shadowLg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: second != null
                ? _PodiumColumn(
                    student: second,
                    rank: 2,
                    color: const Color(0xFFC0C0C0),
                    height: 110,
                    isCurrent: isCurrent(second),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: first != null
                ? _PodiumColumn(
                    student: first,
                    rank: 1,
                    color: AppColors.gold,
                    height: 140,
                    isCurrent: isCurrent(first),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: third != null
                ? _PodiumColumn(
                    student: third,
                    rank: 3,
                    color: const Color(0xFFCD7F32),
                    height: 90,
                    isCurrent: isCurrent(third),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  final Student student;
  final int rank;
  final Color color;
  final double height;
  final bool isCurrent;

  const _PodiumColumn({
    required this.student,
    required this.rank,
    required this.color,
    required this.height,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Colors.white, AppColors.purple100],
                ),
                border: Border.all(color: color, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.45),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  student.initials.toUpperCase(),
                  style: AppTextStyles.subheading.copyWith(
                    color: AppColors.purple800,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            Positioned(
              top: -8,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: AppColors.shadowSm,
                ),
                child: Center(
                  child: Text(
                    '$rank',
                    style: AppTextStyles.subheading.copyWith(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          student.firstName.isNotEmpty
              ? student.firstName
              : student.email.split('@').first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.subheading.copyWith(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
        Text(
          '${student.totalPoints} pts',
          style: AppTextStyles.caption.copyWith(
            color: Colors.white.withValues(alpha: 0.85),
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '$rank',
            style: AppTextStyles.displayLarge.copyWith(
              color: Colors.white,
              fontSize: 24,
            ),
          ),
        ),
      ],
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  RANK TILE â€” scrollable ranking list
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _RankTile extends StatelessWidget {
  final int rank;
  final Student student;
  final bool isCurrent;

  const _RankTile({
    required this.rank,
    required this.student,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(AppSpacing.md),
      elevation: isCurrent ? 1 : 0,
      border: Border.all(
        color: isCurrent ? AppColors.purple300 : AppColors.border,
        width: isCurrent ? 1.5 : 1,
      ),
      color: isCurrent ? AppColors.purple50 : AppColors.surface,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProfileScreen(student: student)),
        );
      },
      child: Row(
        children: [
          Container(
            width: 36,
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: AppTextStyles.subheading.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.purple100, AppColors.purple300],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Text(
                student.initials.toUpperCase(),
                style: AppTextStyles.subheading.copyWith(
                  color: AppColors.purple800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  student.firstName.isNotEmpty
                      ? student.fullName
                      : student.email.split('@').first,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyBold,
                ),
                Text(
                  '${student.totalPoints} points â€¢ ${student.accuracy} accuracy',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          if (isCurrent)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius:
                    BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: const Text(
                'YOU',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  letterSpacing: 1,
                ),
              ),
            )
          else
            Text(
              '${student.totalPoints}',
              style: AppTextStyles.subheading.copyWith(
                color: AppColors.purple700,
                fontSize: 16,
              ),
            ),
        ],
      ),
    );
  }
}
