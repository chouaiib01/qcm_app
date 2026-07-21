import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/friends_service.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';

class ChallengeResultsScreen extends StatefulWidget {
  final String challengeId;
  final String myUid;
  final String opponentUid;
  final String opponentName;
  final int    myScore;
  final int    myCorrect;
  final int    myTime;
  final String subjectName;
  final String subjectEmoji;
  final Color  subjectColor;

  const ChallengeResultsScreen({
    super.key,
    required this.challengeId,
    required this.myUid,
    required this.opponentUid,
    required this.opponentName,
    required this.myScore,
    required this.myCorrect,
    required this.myTime,
    required this.subjectName,
    required this.subjectEmoji,
    required this.subjectColor,
  });

  @override
  State<ChallengeResultsScreen> createState() =>
      _ChallengeResultsScreenState();
}

class _ChallengeResultsScreenState extends State<ChallengeResultsScreen> {
  final _friendsService = FriendsService();
  final _db             = FirestoreService();

  bool _waiting = true;
  int    _opponentScore  = 0;
  int    _opponentCorrect= 0;
  int    _opponentTime   = 0;
  String? _meName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Resolve my name
    final Student? me = await _db.getStudent(widget.myUid);

    if (!mounted) return;
    setState(() {
      _meName = me?.fullName ?? 'You';
    });

    // Listen to the challenge doc
    _friendsService
        .getChallenge(widget.challengeId)
        .then((c) {
      if (!mounted || c == null) return;
      final isMeCreator = c.creatorId == widget.myUid;
      setState(() {
        _opponentScore   = isMeCreator ? c.opponentScore  : c.creatorScore;
        _opponentCorrect = isMeCreator ? c.opponentCorrect: c.creatorCorrect;
        _opponentTime    = isMeCreator ? c.opponentTime   : c.creatorTime;
        _waiting = !(c.isCompleted);
      });
    });
  }

  String _fmtTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (m == 0) return '${s}s';
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  String _outcome() {
    if (_waiting) return 'Waiting for opponent…';
    if (_opponentScore == widget.myScore) return '🤝  Draw';
    if (_opponentScore < widget.myScore)  return '🏆  You Won!';
    return '😔  You Lost';
  }

  Color _outcomeColor() {
    if (_waiting) return AppTheme.points;
    if (_opponentScore == widget.myScore) return AppTheme.points;
    if (_opponentScore < widget.myScore)  return AppTheme.correct;
    return AppTheme.wrong;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 8),
              // Title
              const Text('CHALLENGE RESULT',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  )),
              const SizedBox(height: 12),
              Text('${widget.subjectEmoji}  ${widget.subjectName}',
                  style: TextStyle(
                    color: widget.subjectColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  )),
              const SizedBox(height: 20),

              // Outcome
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _outcomeColor().withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _outcomeColor().withValues(alpha: 0.4),
                      width: 1.5),
                ),
                child: Column(
                  children: [
                    Text(_outcome(),
                        style: TextStyle(
                          color: _outcomeColor(),
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        )),
                    const SizedBox(height: 8),
                    if (!_waiting)
                      Text(
                        widget.myScore > _opponentScore
                            ? 'You won by ${widget.myScore - _opponentScore} pts'
                            : widget.myScore < _opponentScore
                                ? 'Lost by ${_opponentScore - widget.myScore} pts'
                                : 'Same score — great match!',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Comparison cards
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _playerCard(
                      name:           _meName ?? 'You',
                      score:          widget.myScore,
                      correct:        widget.myCorrect,
                      time:           widget.myTime,
                      isMe:           true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _playerCard(
                      name:           widget.opponentName,
                      score:          _opponentScore,
                      correct:        _opponentCorrect,
                      time:           _opponentTime,
                      isMe:           false,
                      waiting:        _waiting,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Stat diff
              if (!_waiting) _StatsDiff(
                myScore:         widget.myScore,
                opponentScore:   _opponentScore,
                myCorrect:       widget.myCorrect,
                opponentCorrect: _opponentCorrect,
                myTime:          widget.myTime,
                opponentTime:    _opponentTime,
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.popUntil(
                      context, (r) => r.isFirst),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.subjectColor,
                    foregroundColor: AppTheme.background,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Back to Home',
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

  Widget _playerCard({
    required String name,
    required int    score,
    required int    correct,
    required int    time,
    required bool   isMe,
    bool           waiting = false,
  }) {
    final color = isMe ? AppTheme.correct : AppTheme.points;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.15),
                  border: Border.all(color: color.withValues(alpha: 0.5)),
                ),
                child: Center(
                  child: Text(
                    isMe ? '👤' : widget.opponentName.isNotEmpty
                        ? widget.opponentName[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Score',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
              )),
          Text(
            waiting ? '—' : '$score',
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Correct',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                      )),
                  Text(waiting ? '—' : '$correct',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      )),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Time',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                      )),
                  Text(waiting ? '—' : _fmtTime(time),
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      )),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsDiff extends StatelessWidget {
  final int myScore;
  final int opponentScore;
  final int myCorrect;
  final int opponentCorrect;
  final int myTime;
  final int opponentTime;
  const _StatsDiff({
    required this.myScore,
    required this.opponentScore,
    required this.myCorrect,
    required this.opponentCorrect,
    required this.myTime,
    required this.opponentTime,
  });

  @override
  Widget build(BuildContext context) {
    final scoreDelta   = myScore - opponentScore;
    final correctDelta = myCorrect - opponentCorrect;
    final timeDelta    = myTime    - opponentTime;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('COMPARISON',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              )),
          const SizedBox(height: 12),
          _diffRow('Score',   scoreDelta),
          _diffRow('Correct', correctDelta),
          _diffRow('Time',    -timeDelta), // less time is better
        ],
      ),
    );
  }

  Widget _diffRow(String label, int delta) {
    String text;
    Color color;
    if (delta == 0) {
      text = 'Even';
      color = AppTheme.textMuted;
    } else if (delta > 0) {
      text = '+${delta > 0 ? delta : -delta}';
      color = AppTheme.correct;
    } else {
      text = '-${-delta}';
      color = AppTheme.wrong;
    }
    final isTime = label == 'Time';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              )),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Text(
              isTime && delta < 0
                  ? '+$delta'
                  : (isTime && delta > 0
                      ? '+${-delta} (slower)'
                      : text),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
