import 'dart:async';
import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../models/subject.dart';
import '../models/question.dart';
import '../models/student.dart';
import '../widgets/option_button.dart';
import '../widgets/hearts_widget.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import 'results_screen.dart';
import 'fake_ad_screen.dart';

class QuizScreen extends StatefulWidget {
  final Subject subject;
  final List<Question> questions;
  final Student student;
  final bool isGuest;

  const QuizScreen({
    super.key,
    required this.subject,
    required this.questions,
    required this.student,
    this.isGuest = false,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int  _currentIndex    = 0;
  int? _selectedIndex;
  final List<bool> _results   = [];
  final List<int>  _timesUsed = [];
  int  _totalTimeUsed         = 0;
  int  _hearts                = 5;

  static const int _maxSeconds = 30;
  int    _secondsLeft          = _maxSeconds;
  Timer? _timer;

  Question get _currentQuestion => widget.questions[_currentIndex];
  bool     get _answered        => _selectedIndex != null;

  @override
  void initState() {
    super.initState();
    _hearts = widget.student.hearts;
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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
    if (_answered) return;
    _handleWrongAnswer();
    setState(() => _selectedIndex = -1);
  }

  void _stopTimer() => _timer?.cancel();
  int  get _secondsUsed => _maxSeconds - _secondsLeft;

  // Handle losing a heart on wrong answer (free plan only)
  Future<void> _handleWrongAnswer() async {
    if (!widget.student.isFree) return;
    if (_hearts <= 0) return;

    setState(() => _hearts--);

    // Save to Firestore
    final userId = AuthService().currentUser?.uid;
    if (userId != null) {
      await FirestoreService().updateHearts(
        userId: userId,
        hearts: _hearts,
      );
    }

    // No hearts left → show ad
    if (_hearts <= 0 && mounted) {
      final refilled = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const FakeAdScreen()),
      );
      if (refilled == true) {
        setState(() => _hearts = 5);
        final userId = AuthService().currentUser?.uid;
        if (userId != null) {
          await FirestoreService().updateHearts(
              userId: userId, hearts: 5);
        }
      }
    }
  }

  void _selectAnswer(int index) {
    if (_answered) return;
    _stopTimer();

    final isCorrect = index == _currentQuestion.correctIndex;
    if (!isCorrect) _handleWrongAnswer();

    setState(() => _selectedIndex = index);
  }

  void _nextQuestion() {
    final isCorrect = _selectedIndex == _currentQuestion.correctIndex;
    _results.add(isCorrect);
    _timesUsed.add(_secondsUsed);
    _totalTimeUsed += _secondsUsed;

    if (_currentIndex + 1 < widget.questions.length) {
      setState(() {
        _currentIndex++;
        _selectedIndex = null;
      });
      _startTimer();
    } else {
      _finishQuiz();
    }
  }

  void _finishQuiz() {
    final score  = _results.where((r) => r).length;
    final earned = score * 10;

    // Only save stats for paid users
    if (!widget.isGuest && widget.student.isPaid) {
      final userId = AuthService().currentUser?.uid;
      if (userId != null) {
        FirestoreService().updateStudentStats(
          userId:         userId,
          subjectId:      widget.subject.id,
          pointsEarned:   earned,
          correctAnswers: score,
          timeUsed:       _totalTimeUsed,
          score:          score,
          totalQuestions: widget.questions.length,
        );
      }
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          subject:      widget.subject,
          questions:    widget.questions,
          results:      _results,
          timesUsed:    _timesUsed,
          pointsEarned: widget.student.isPaid ? earned : 0,
          student:      widget.student,
          isGuest:      widget.isGuest,
        ),
      ),
    );
  }

  OptionState _getOptionState(int index) {
    if (!_answered) return OptionState.idle;
    if (index == _currentQuestion.correctIndex) return OptionState.correct;
    if (index == _selectedIndex) return OptionState.wrong;
    return OptionState.disabled;
  }

  Color get _timerColor {
    if (_secondsLeft > 20) return AppTheme.correct;
    if (_secondsLeft > 10) return AppTheme.points;
    return AppTheme.wrong;
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_currentIndex + 1) / widget.questions.length;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top bar ────────────────────────────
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
                      '${widget.subject.emoji}  ${widget.subject.name}',
                      style: TextStyle(
                        color: widget.subject.color,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  // Hearts for free plan
                  if (widget.student.isFree)
                    HeartsWidget(hearts: _hearts),
                  const SizedBox(width: 8),
                  // Timer
                  _CircularTimer(
                    secondsLeft: _secondsLeft,
                    maxSeconds:  _maxSeconds,
                    color:       _timerColor,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Progress bar ───────────────────────
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppTheme.cardBorder,
                  valueColor: AlwaysStoppedAnimation<Color>(
                      widget.subject.color),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Question ${_currentIndex + 1} of ${widget.questions.length}',
                  style: const TextStyle(
                      color: AppTheme.textMuted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 20),

              // ── Question ───────────────────────────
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

              // ── Time up banner ─────────────────────
              if (_answered && _selectedIndex == -1)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.wrong.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.wrong.withOpacity(0.4)),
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

              // ── Options ────────────────────────────
              ...List.generate(_currentQuestion.options.length, (i) {
                final letters = ['A', 'B', 'C', 'D'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OptionButton(
                    letter: letters[i],
                    text:   _currentQuestion.options[i],
                    state:  _getOptionState(i),
                    onTap:  () => _selectAnswer(i),
                  ),
                );
              }),

              // ── Explanation ────────────────────────
              if (_answered) ...[
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: (_selectedIndex == _currentQuestion.correctIndex
                            ? AppTheme.correct
                            : AppTheme.wrong)
                        .withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: (_selectedIndex ==
                                  _currentQuestion.correctIndex
                              ? AppTheme.correct
                              : AppTheme.wrong)
                          .withOpacity(0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _selectedIndex ==
                                    _currentQuestion.correctIndex
                                ? '✓  Correct!'
                                : '✗  Not quite!',
                            style: TextStyle(
                              color: _selectedIndex ==
                                      _currentQuestion.correctIndex
                                  ? AppTheme.correct
                                  : AppTheme.wrong,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              borderRadius:
                                  BorderRadius.circular(99),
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
                                        fontWeight:
                                            FontWeight.w600)),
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
                            backgroundColor: widget.subject.color,
                            foregroundColor: AppTheme.background,
                            padding: const EdgeInsets.symmetric(
                                vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(11),
                            ),
                          ),
                          child: Text(
                            _currentIndex + 1 <
                                    widget.questions.length 
                                ? 'Next Question →'
                                : 'See My Results →',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700),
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

// ── Circular Timer ────────────────────────────────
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
      width: 48, height: 48,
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
            child: Text(
              '$secondsLeft',
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}