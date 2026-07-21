import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/friend.dart';
import '../models/subject.dart';
import '../services/friends_service.dart';
import '../services/firestore_service.dart';
import 'challenge_quiz_screen.dart';

class ChallengeSetupScreen extends StatefulWidget {
  final String myUid;
  final Friend? friend;
  const ChallengeSetupScreen({
    super.key,
    required this.myUid,
    this.friend,
  });

  @override
  State<ChallengeSetupScreen> createState() => _ChallengeSetupScreenState();
}

class _ChallengeSetupScreenState extends State<ChallengeSetupScreen> {
  final _service = FriendsService();
  final _firestoreService = FirestoreService();
  String? _subjectId;
  String? _subjectName;
  String? _subjectEmoji;
  Color? _subjectColor;
  int _numQuestions = 5;
  bool _creating = false;

  Friend? _selectedFriend;
  bool _loadingFriends = false;
  List<Friend> _friends = [];

  bool _loadingSubjects = true;
  List<Subject> _subjects = [];

  @override
  void initState() {
    super.initState();
    _selectedFriend = widget.friend;
    if (_selectedFriend == null) {
      _loadFriends();
    }
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    setState(() => _loadingSubjects = true);
    try {
      final subjects = await _firestoreService.getSubjects();
      if (!mounted) return;
      setState(() {
        _subjects = subjects;
        _loadingSubjects = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSubjects = false);
    }
  }

  Future<void> _loadFriends() async {
    setState(() => _loadingFriends = true);
    try {
      final friends = await _service.getFriends(widget.myUid);
      if (!mounted) return;
      setState(() {
        _friends = friends;
        _loadingFriends = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingFriends = false);
    }
  }

  Future<void> _createChallenge() async {
    if (_subjectId == null || _selectedFriend == null) return;
    setState(() => _creating = true);
    final ts = DateTime.now().millisecondsSinceEpoch;
    final questionSetId = '${_subjectId}_$ts';
    final result = await _service.createChallenge(
      creatorId: widget.myUid,
      opponentId: _selectedFriend!.uid,
      subjectId: _subjectId!,
      questionSetId: questionSetId,
    );
    if (!mounted) return;
    if (!result.ok) {
      final err = result.error ?? 'Could not create challenge.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
      setState(() => _creating = false);
      return;
    }

    final challengeId = result.challengeId!;
    _goToChallengeQuiz(challengeId, questionSetId);
  }

  void _goToChallengeQuiz(String challengeId, String questionSetId) {
    final opp = _selectedFriend!;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengeQuizScreen(
          challengeId: challengeId,
          isCreator: true,
          myUid: widget.myUid,
          opponentUid: opp.uid,
          opponentName: opp.username,
          subjectId: _subjectId!,
          subjectName: _subjectName!,
          subjectEmoji: _subjectEmoji!,
          subjectColor: _subjectColor!,
          questionSetId: questionSetId,
          numQuestions: _numQuestions,
        ),
      ),
    );
  }

  bool get _canStart =>
      _subjectId != null &&
      _selectedFriend != null &&
      !_creating;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                  ),
                  Text('Challenge', style: AppTheme.subheading),
                ],
              ),
              const SizedBox(height: 16),

              // ── Opponent section ──
              if (_selectedFriend != null)
                _OpponentCard(friend: _selectedFriend!)
              else ...[
                Text('CHOOSE AN OPPONENT', style: AppTheme.label),
                const SizedBox(height: 10),
                if (_loadingFriends)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(
                        color: AppColors.purple600,
                      ),
                    ),
                  )
                else if (_friends.isEmpty)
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
                        const Icon(Icons.people_outline,
                            color: AppTheme.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'You need friends to challenge. Add friends from the Friends tab.',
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
                  ..._friends.map((f) => GestureDetector(
                        onTap: () =>
                            setState(() => _selectedFriend = f),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.purple100,
                                      AppColors.purple300
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    f.initials,
                                    style: AppTextStyles.subheading.copyWith(
                                      color: AppColors.purple800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      f.username,
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'Lvl ${f.level} · ${f.xp} XP',
                                      style: TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: AppTheme.textMuted, size: 20),
                            ],
                          ),
                        ),
                      )),
                const SizedBox(height: 16),
              ],

              // ── Subject section ──
              const SizedBox(height: 12),
              Text('CHOOSE A SUBJECT', style: AppTheme.label),
              const SizedBox(height: 12),
              if (_loadingSubjects)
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
                          'No subjects available. Please try again later.',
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
                ..._subjects.map((s) {
                  final selected = _subjectId == s.id;
                  final color = s.color;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _subjectId = s.id;
                      _subjectName = s.name;
                      _subjectEmoji = s.emoji;
                      _subjectColor = color;
                    }),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color:
                            selected ? color.withValues(alpha: 0.12) : AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? color : AppTheme.cardBorder,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(s.emoji,
                              style: const TextStyle(fontSize: 22)),
                          const SizedBox(width: 12),
                          Text(s.name,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              )),
                          const Spacer(),
                          if (selected)
                            Icon(Icons.check_circle, color: color, size: 22),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 16),

              // ── Number of questions ──
              Text('NUMBER OF QUESTIONS', style: AppTheme.label),
              const SizedBox(height: 12),
              Row(
                children: [5, 10, 15, 20].map((n) {
                  final selected = _numQuestions == n;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _numQuestions = n),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppTheme.correct.withValues(alpha: 0.15)
                              : AppTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                selected ? AppTheme.correct : AppTheme.cardBorder,
                          ),
                        ),
                        child: Center(
                          child: Text('$n',
                              style: TextStyle(
                                color: selected
                                    ? AppTheme.correct
                                    : AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              )),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _canStart ? _createChallenge : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.points,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppTheme.cardBorder,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('⚡  Start Challenge',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          )),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpponentCard extends StatelessWidget {
  final Friend friend;
  const _OpponentCard({required this.friend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.correct.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.correct.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.correct.withValues(alpha: 0.15),
              border:
                  Border.all(color: AppTheme.correct.withValues(alpha: 0.5)),
            ),
            child: Center(
              child: Text(
                friend.initials,
                style: const TextStyle(
                  color: AppTheme.correct,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Challenging',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    )),
                Text(friend.username,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    )),
              ],
            ),
          ),
          const Text('⚡', style: TextStyle(fontSize: 30)),
        ],
      ),
    );
  }
}
