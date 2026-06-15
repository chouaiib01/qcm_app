import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants/app_theme.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class LeaderboardScreen extends StatefulWidget {
  final Student? currentStudent;
  const LeaderboardScreen({super.key, this.currentStudent});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final _firestoreService = FirestoreService();
  final _authService      = AuthService();
  List<Student> _students = [];
  bool _isLoading         = true;

  @override
  void initState() {
    super.initState();
    _testFirestore();
  }

  Future<void> _testFirestore() async {
    print('Testing Firestore connection...');
    try {
      final db       = FirebaseFirestore.instance;
      final snapshot = await db.collection('students').get();
      print('Total students found: ${snapshot.docs.length}');
      for (var doc in snapshot.docs) {
        print('Student: ${doc.data()}');
      }
      _loadLeaderboard();
    } catch (e) {
      print('Firestore test error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadLeaderboard() async {
    try {
      final students = await _firestoreService.getLeaderboard();
      print('Leaderboard loaded: ${students.length} students');
      if (mounted) {
        setState(() {
          _students  = students;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Leaderboard error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _isCurrentUser(Student s) =>
      s.id == _authService.currentUser?.uid;

  String _getMedal(int rank) {
    switch (rank) {
      case 1:  return '🥇';
      case 2:  return '🥈';
      case 3:  return '🥉';
      default: return '#$rank';
    }
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:  return const Color(0xFFFFD700);
      case 2:  return const Color(0xFFC0C0C0);
      case 3:  return const Color(0xFFCD7F32);
      default: return AppTheme.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                  ),
                  Text('Leaderboard', style: AppTheme.subheading),
                  const Spacer(),
                  IconButton(
                    onPressed: _testFirestore,
                    icon: const Icon(Icons.refresh,
                        color: AppTheme.textMuted, size: 20),
                  ),
                ],
              ),
            ),

            if (_isLoading)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                          color: AppTheme.correct),
                      SizedBox(height: 16),
                      Text('Loading leaderboard...',
                          style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 14)),
                    ],
                  ),
                ),
              )
            else if (_students.isEmpty)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('🏆',
                          style: TextStyle(fontSize: 48)),
                      SizedBox(height: 16),
                      Text(
                        'No students yet!\nBe the first to take a quiz.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 15),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadLeaderboard,
                  color: AppTheme.correct,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [

                      // ── Podium (top 3) ────────────
                      if (_students.isNotEmpty) ...[
  _buildPodium(),
  const SizedBox(height: 24),
],

                      // ── Rest of list ──────────────
                      if (_students.length > 1) ...[
                        Text('FULL RANKINGS', style: AppTheme.label),
                        const SizedBox(height: 12),
                        ..._students
                            .skip(3)
                            .toList()
                            .asMap()
                            .entries
                            .map((entry) {
                          final rank    = entry.key + 4;
                          final student = entry.value;
                          return _buildRow(rank, student);
                        }),
                      ],

                      // ── Not in top 10 ─────────────
                      if (widget.currentStudent != null &&
                          !_students.any((s) =>
                              s.id == _authService.currentUser?.uid)) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.correct.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppTheme.correct
                                    .withOpacity(0.3)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline,
                                  color: AppTheme.correct, size: 16),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'You\'re not in top 10 yet. Keep going! 💪',
                                  style: TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Podium ───────────────────────────────────────
  Widget _buildPodium() {
    final first  = _students[0];
    final second = _students.length > 1 ? _students[1] : null;
    final third  = _students.length > 2 ? _students[2] : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        children: [
          const Text('🏆  Top Rankings',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              )),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (second != null)
                _buildPodiumItem(
                  student: second,
                  rank:    2,
                  medal:   '🥈',
                  color:   const Color(0xFFC0C0C0),
                  height:  80,
                ),
              _buildPodiumItem(
                student: first,
                rank:    1,
                medal:   '🥇',
                color:   const Color(0xFFFFD700),
                height:  110,
              ),
              if (third != null)
                _buildPodiumItem(
                  student: third,
                  rank:    3,
                  medal:   '🥉',
                  color:   const Color(0xFFCD7F32),
                  height:  60,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumItem({
    required Student student,
    required int rank,
    required String medal,
    required Color color,
    required double height,
  }) {
    final isMe = _isCurrentUser(student);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(medal, style: const TextStyle(fontSize: 26)),
        const SizedBox(height: 6),
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.15),
            border: Border.all(
                color: color, width: isMe ? 3 : 1.5),
          ),
          child: Center(
            child: Text(
              student.initials,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          student.email.split('@')[0],
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${student.totalPoints} pts',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 72,
          height: height,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: const BorderRadius.only(
              topLeft:  Radius.circular(8),
              topRight: Radius.circular(8),
            ),
            border: Border.all(color: color.withOpacity(0.4)),
          ),
          child: Center(
            child: Text(
              '#$rank',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── List Row ─────────────────────────────────────
  Widget _buildRow(int rank, Student student) {
    final isMe  = _isCurrentUser(student);
    final color = _getRankColor(rank);
    final medal = _getMedal(rank);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMe
            ? AppTheme.correct.withOpacity(0.08)
            : AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMe
              ? AppTheme.correct.withOpacity(0.4)
              : AppTheme.cardBorder,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(medal,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ),
          const SizedBox(width: 10),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.correct.withOpacity(0.1),
              border: Border.all(
                  color: isMe
                      ? AppTheme.correct
                      : AppTheme.cardBorder),
            ),
            child: Center(
              child: Text(
                student.initials,
                style: TextStyle(
                  color: isMe
                      ? AppTheme.correct
                      : AppTheme.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      student.email.split('@')[0],
                      style: TextStyle(
                        color: isMe
                            ? AppTheme.correct
                            : AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color:
                              AppTheme.correct.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text('You',
                            style: TextStyle(
                              color: AppTheme.correct,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            )),
                      ),
                    ],
                  ],
                ),
                Text(
                  '${student.levelIcon} ${student.levelName}',
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${student.totalPoints}',
                style: TextStyle(
                  color: isMe ? AppTheme.correct : AppTheme.points,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const Text('pts',
                  style: TextStyle(
                      color: AppTheme.textMuted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}