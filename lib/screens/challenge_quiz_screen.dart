import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/question.dart';
import '../services/friends_service.dart';
import '../services/firestore_service.dart';
import '../widgets/option_button.dart';
import 'challenge_results_screen.dart';

class ChallengeQuizScreen extends StatefulWidget {
  final String  challengeId;
  final bool    isCreator;
  final String  myUid;
  final String  opponentUid;
  final String  opponentName;
  final String  subjectId;
  final String  subjectName;
  final String  subjectEmoji;
  final Color   subjectColor;
  final String  questionSetId;
  final int     numQuestions;

  const ChallengeQuizScreen({
    super.key,
    required this.challengeId,
    required this.isCreator,
    required this.myUid,
    required this.opponentUid,
    required this.opponentName,
    required this.subjectId,
    required this.subjectName,
    required this.subjectEmoji,
    required this.subjectColor,
    required this.questionSetId,
    required this.numQuestions,
  });

  @override
  State<ChallengeQuizScreen> createState() => _ChallengeQuizScreenState();
}

class _ChallengeQuizScreenState extends State<ChallengeQuizScreen> {
  final _friendsService = FriendsService();
  final _firestoreService = FirestoreService();

  List<Question> _questions = [];
  bool _loading = true;
  String? _error;

  int  _currentIndex    = 0;
  final Set<int> _selectedIndexes = <int>{};
  bool _submitted = false;
  String? _lastMessageKey;

  final List<double> _results = [];
  final List<int>    _timesUsed = [];
  int  _totalTimeUsed = 0;
  int  _pendingScore  = 0;

  static const int _maxSeconds = 30;
  int    _secondsLeft = _maxSeconds;
  Timer? _timer;

  bool get _hasSelection => _selectedIndexes.isNotEmpty;
  Question get _currentQuestion => _questions[_currentIndex];

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    try {
      final all = await _firestoreService.getQuestions(widget.subjectId);
      // Deterministic shuffle based on questionSetId so both players
      // see the same questions in the same order.
      all.shuffle(_SeededRandom(_seedFor(widget.questionSetId)));
      final picked = all.take(widget.numQuestions).toList();
      if (picked.isEmpty) {
        setState(() {
          _loading = false;
          _error   = 'No questions available for this subject.';
        });
        return;
      }
      setState(() {
        _questions = picked;
        _loading   = false;
      });
      _startTimer();
    } catch (e) {
      setState(() {
        _loading = false;
        _error   = 'Failed to load questions: $e';
      });
    }
  }

  // Deterministic seed: same questionSetId always yields the same order.
  static int _seedFor(String s) {
    int h = 0;
    for (final c in s.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h == 0 ? 1 : h;
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _maxSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) {
        t.cancel();
        _onTimeUp();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _onTimeUp() {
    if (_submitted) return;
    setState(() {
      _selectedIndexes.add(-1);
      _submitted = true;
      _lastMessageKey = 'wrong';
    });
    _results.add(0.0);
    _timesUsed.add(_secondsUsed);
    _totalTimeUsed += _secondsUsed;
  }

  void _stopTimer() => _timer?.cancel();
  int get _secondsUsed => _maxSeconds - _secondsLeft;

  void _toggleAnswer(int index) {
    if (_submitted) return;
    setState(() {
      if (_selectedIndexes.contains(index)) {
        _selectedIndexes.remove(index);
      } else {
        _selectedIndexes.add(index);
      }
    });
  }

  void _submitAnswer() {
    if (_selectedIndexes.isEmpty || _submitted) return;
    _stopTimer();

    final correct = _currentQuestion.correctIndexes;
    final totalCorrect = correct.length;
    int correctPicks = 0;
    for (final idx in _selectedIndexes) {
      if (idx >= 0 && correct.contains(idx)) correctPicks++;
    }
    final pickedAnyWrong = _selectedIndexes.any(
      (idx) => idx < 0 || !correct.contains(idx),
    );

    double score;
    String messageKey;
    if (pickedAnyWrong) {
      score = 0.0;
      messageKey = 'wrong';
    } else if (totalCorrect == 1) {
      score = 1.0;
      messageKey = 'correct';
    } else if (correctPicks == totalCorrect) {
      score = 1.0;
      messageKey = 'correct';
    } else if (correctPicks > 0) {
      score = 0.5;
      messageKey = 'partial';
    } else {
      score = 0.0;
      messageKey = 'wrong';
    }

    final earned = (score * 10).round();

    setState(() {
      _submitted = true;
      _lastMessageKey = messageKey;
    });

    _results.add(score);
    _timesUsed.add(_secondsUsed);
    _totalTimeUsed += _secondsUsed;

    // Accumulate earned points across questions
    _pendingScore += earned;
  }

  Future<void> _nextQuestion() async {
    if (_currentIndex + 1 < _questions.length) {
      setState(() {
        _currentIndex++;
        _selectedIndexes.clear();
        _submitted = false;
        _lastMessageKey = null;
      });
      _startTimer();
    } else {
      await _finishChallenge();
    }
  }

  Future<void> _finishChallenge() async {
    final totalCorrect = _results.where((r) => r >= 1.0).length;
    final totalScore   = _pendingScore;
    try {
      await _friendsService.submitChallengeResult(
        challengeId:    widget.challengeId,
        player:         widget.isCreator ? 'creator' : 'opponent',
        score:          totalScore,
        correctAnswers: totalCorrect,
        timeUsed:       _totalTimeUsed,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save result: $e')),
      );
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengeResultsScreen(
          challengeId:  widget.challengeId,
          myUid:        widget.myUid,
          opponentUid:  widget.opponentUid,
          opponentName: widget.opponentName,
          myScore:      totalScore,
          myCorrect:    totalCorrect,
          myTime:       _totalTimeUsed,
          subjectName:  widget.subjectName,
          subjectEmoji: widget.subjectEmoji,
          subjectColor: widget.subjectColor,
        ),
      ),
    );
  }

  OptionState _getOptionState(int index) {
    if (!_submitted) {
      if (_selectedIndexes.contains(index)) return OptionState.selected;
      return OptionState.idle;
    }
    if (_currentQuestion.isCorrect(index)) return OptionState.correct;
    if (_selectedIndexes.contains(index) &&
        !_currentQuestion.isCorrect(index)) {
      return OptionState.wrong;
    }
    return OptionState.disabled;
  }

  Color get _timerColor {
    if (_secondsLeft > 20) return AppTheme.correct;
    if (_secondsLeft > 10) return AppTheme.points;
    return AppTheme.wrong;
  }

  String get _resultMessage {
    switch (_lastMessageKey) {
      case 'correct': return '✓  Correct!';
      case 'partial': return '~  Not enough!';
      case 'wrong':
      default:        return '✗  Not quite!';
    }
  }

  Color get _resultMessageColor {
    switch (_lastMessageKey) {
      case 'correct': return AppTheme.correct;
      case 'partial': return AppTheme.points;
      case 'wrong':
      default:        return AppTheme.wrong;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child:
            CircularProgressIndicator(color: AppTheme.correct)),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(_error!,
                  style: const TextStyle(color: AppTheme.wrong)),
            ),
          ),
        ),
      );
    }
    final progress = (_currentIndex + 1) / _questions.length;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      _stopTimer();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                  ),
                  Expanded(
                    child: Text(
                      '${widget.subjectEmoji}  ${widget.subjectName}',
                      style: TextStyle(
                        color: widget.subjectColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.points.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color:
                              AppTheme.points.withValues(alpha: 0.4)),
                    ),
                    child: const Text('⚡ CHALLENGE',
                        style: TextStyle(
                          color: AppTheme.points,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        )),
                  ),
                  const SizedBox(width: 8),
                  _CircularTimer(
                    secondsLeft: _secondsLeft,
                    maxSeconds:  _maxSeconds,
                    color:       _timerColor,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Opponent label
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.correct.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flash_on,
                        color: AppTheme.correct, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'You vs ${widget.opponentName}',
                        style: const TextStyle(
                          color: AppTheme.correct,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppTheme.cardBorder,
                  valueColor: AlwaysStoppedAnimation<Color>(
                      widget.subjectColor),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Question ${_currentIndex + 1} of ${_questions.length}',
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 20),

              // Question
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Text(
                  _currentQuestion.text,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Time up banner
              if (_submitted && _selectedIndexes.contains(-1))
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.wrong.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.wrong.withValues(alpha: 0.4)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.timer_off,
                          color: AppTheme.wrong, size: 16),
                      SizedBox(width: 8),
                      Text("Time's up!",
                          style: TextStyle(
                              color: AppTheme.wrong,
                              fontWeight: FontWeight.w700,
                              fontSize: 14)),
                    ],
                  ),
                ),

              // Options
              ...List.generate(_currentQuestion.options.length, (i) {
                final letters = ['A', 'B', 'C', 'D'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OptionButton(
                    letter: letters[i],
                    text:   _currentQuestion.options[i],
                    state:  _getOptionState(i),
                    onTap:  () => _toggleAnswer(i),
                  ),
                );
              }),

              // Check button
              if (!_submitted) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: !_hasSelection ? null : _submitAnswer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.subjectColor,
                      foregroundColor: AppTheme.background,
                      disabledBackgroundColor: AppTheme.cardBorder,
                      disabledForegroundColor: AppTheme.textMuted,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11)),
                    ),
                    child: const Text('Check',
                        style: TextStyle(
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],

              // Explanation + Next
              if (_submitted) ...[
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _resultMessageColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _resultMessageColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_resultMessage,
                              style: TextStyle(
                                color: _resultMessageColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              )),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                  color: AppTheme.cardBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined,
                                    color: AppTheme.textMuted,
                                    size: 12),
                                const SizedBox(width: 4),
                                Text('${_secondsUsed}s',
                                    style: const TextStyle(
                                      color: AppTheme.textMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    )),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _currentQuestion.explanation,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          height: 1.65,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _nextQuestion,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.subjectColor,
                            foregroundColor: AppTheme.background,
                            padding: const EdgeInsets.symmetric(
                                vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(11)),
                          ),
                          child: Text(
                            _currentIndex + 1 < _questions.length
                                ? 'Next Question →'
                                : 'Finish Challenge →',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SeededRandom implements Random {
  int _seed;
  _SeededRandom(this._seed);
  @override
  bool nextBool() => nextInt(2) == 0;
  @override
  double nextDouble() => (nextInt(1 << 32)) / (1 << 32);
  @override
  int nextInt(int max) {
    // Linear-congruential generator
    _seed = (_seed * 1103515245 + 12345) & 0x7fffffff;
    return _seed % max;
  }
}

class _CircularTimer extends StatelessWidget {
  final int secondsLeft;
  final int maxSeconds;
  final Color color;
  const _CircularTimer({
    required this.secondsLeft,
    required this.maxSeconds,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: 1.0,
            strokeWidth: 4,
            valueColor: AlwaysStoppedAnimation<Color>(
                AppTheme.cardBorder),
          ),
          CircularProgressIndicator(
            value: secondsLeft / maxSeconds,
            strokeWidth: 4,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          Center(
            child: Text('$secondsLeft',
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                )),
          ),
        ],
      ),
    );
  }
}
