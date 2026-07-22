import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/subject.dart';
import '../models/question.dart';
import '../models/student.dart';
import '../widgets/professor_nova_widget.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/quiz_mode.dart';

class QuizScreen extends StatefulWidget {
  final Subject subject;
  final List<Question> questions;
  final Student student;
  final bool isGuest;
  final QuizMode? quizMode;
  final String? quizChapter;
  final Map<String, dynamic>? resumeData;

  const QuizScreen({
    super.key,
    required this.subject,
    required this.questions,
    required this.student,
    this.isGuest = false,
    this.quizMode,
    this.quizChapter,
    this.resumeData,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const int _maxSeconds = 30;

  int _currentIndex = 0;
  final Set<int> _selectedIndexes = <int>{};
  bool _submitted = false;
  String? _lastMessageKey;
  final List<int> _pointsPerQuestion = [];
  final List<double> _results = [];
  final List<int> _timesUsed = [];
  int _totalTimeUsed = 0;
  int _previouslyAppliedCount = 0;
  int _secondsLeft = _maxSeconds;
  Timer? _timer;
  NovaState _novaState = NovaState.thinking;
  bool _showNova = true;

  /// Total number of questions in the chapter being quizzed. Loaded once
  /// per quiz session so we don't refetch on every per-question progress
  /// write.
  int? _chapterTotalCache;

  late final AnimationController _slideController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.resumeData != null) {
      _currentIndex = widget.resumeData!['currentIndex'] as int? ?? 0;
      final results = widget.resumeData!['results'] as List<dynamic>?;
      if (results != null) {
        _results.addAll(results.cast<double>());
      }
      final points = widget.resumeData!['points'] as List<dynamic>?;
      if (points != null) {
        _pointsPerQuestion.addAll(points.cast<int>());
      }
      final times = widget.resumeData!['times'] as List<dynamic>?;
      if (times != null) {
        _timesUsed.addAll(times.cast<int>());
      }
      _totalTimeUsed = widget.resumeData!['totalTimeUsed'] as int? ?? 0;
      _previouslyAppliedCount = widget.resumeData!['statsAppliedCount'] as int? ?? 0;
    }
    _startTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _slideController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _saveCheckpoint();
    }
  }

  void _trackChapterProgress(int questionIndex) {
    if (widget.isGuest) return;
    if (questionIndex >= _results.length) return;
    if (questionIndex >= widget.questions.length) return;
    final userId = AuthService().currentUser?.uid;
    if (userId == null) return;
    final chapter = widget.quizChapter ?? '';
    if (chapter.isEmpty) return;
    final questionId = widget.questions[questionIndex].id;

    // Lazily resolve the chapter's total question count, then save the
    // unique answered ID + the latest total in a single Firestore write.
    _resolveChapterTotal().then((total) {
      if (!mounted) return;
      FirestoreService().updateChapterProgress(
        userId: userId,
        subjectId: widget.subject.id,
        chapter: chapter,
        questionId: questionId,
        totalQuestionsInChapter: total,
      );
    });
  }

  Future<int> _resolveChapterTotal() async {
    if (_chapterTotalCache != null) return _chapterTotalCache!;
    final chapter = widget.quizChapter ?? '';
    if (chapter.isEmpty) return 0;
    try {
      final questions =
          await FirestoreService().getQuestionsForChapter(widget.subject.id, chapter);
      _chapterTotalCache = questions.length;
      return questions.length;
    } catch (e) {
      return 0;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = _maxSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        t.cancel();
        if (!_submitted) _onTimeout();
      }
    });
  }

  void _onTimeout() {
    if (!mounted) return;
    setState(() {
      _submitted = true;
      _lastMessageKey = 'wrong';
      _novaState = NovaState.sad;
      _pointsPerQuestion.add(0);
      _results.add(0.0);
      _timesUsed.add(_maxSeconds);
      _totalTimeUsed += _maxSeconds;
    });
    _saveCheckpoint();
    _trackChapterProgress(_currentIndex);
  }

  Future<void> _saveCheckpoint() async {
    if (widget.isGuest) return;
    final userId = AuthService().currentUser?.uid;
    if (userId == null) return;
    try {
      await FirestoreService().saveQuizCheckpoint(
        userId: userId,
        subjectId: widget.subject.id,
        chapter: widget.quizChapter ?? '',
        questionIds: widget.questions.map((q) => q.id).toList(),
        currentIndex: _currentIndex,
        results: List.from(_results),
        points: List.from(_pointsPerQuestion),
        times: List.from(_timesUsed),
        totalTimeUsed: _totalTimeUsed,
      );
    } catch (e) {
      debugPrint('Error saving checkpoint: $e');
    }
  }

  void _toggleOption(int index) {
    if (_submitted) return;
    setState(() {
      if (_selectedIndexes.contains(index)) {
        _selectedIndexes.remove(index);
      } else {
        _selectedIndexes.add(index);
      }
    });
  }

  void _submit() {
    if (_submitted) return;
    final question = widget.questions[_currentIndex];
    final correct = question.correctIndexes.toSet();
    final picked = _selectedIndexes;
    final used = _maxSeconds - _secondsLeft;

    int pts;
    String message;
    NovaState nova;
    if (picked.isEmpty) {
      pts = 0;
      message = 'wrong';
      nova = NovaState.sad;
    } else if (picked.containsAll(correct) && correct.containsAll(picked)) {
      pts = 10;
      message = 'correct';
      nova = NovaState.happy;
    } else {
      final correctPicks = picked.intersection(correct).length;
      final wrongPicks = picked.difference(correct).length;
      final onlyCorrectMissed = (correct.length - correctPicks) == 0;
      if (onlyCorrectMissed && wrongPicks == 0) {
        pts = 0;
        message = 'wrong';
        nova = NovaState.sad;
      } else if (correctPicks > 0) {
        pts = 5;
        message = 'partial';
        nova = NovaState.thinking;
      } else {
        pts = 0;
        message = 'wrong';
        nova = NovaState.sad;
      }
    }

    final result = pts == 10 ? 1.0 : (pts == 5 ? 0.5 : 0.0);

    setState(() {
      _submitted = true;
      _lastMessageKey = message;
      _novaState = nova;
      _pointsPerQuestion.add(pts);
      _results.add(result);
      _timesUsed.add(used);
      _totalTimeUsed += used;
    });
    _saveCheckpoint();
    _trackChapterProgress(_currentIndex);
  }

  Future<void> _next() async {
    _timer?.cancel();
    if (_currentIndex < widget.questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedIndexes.clear();
        _submitted = false;
        _lastMessageKey = null;
        _novaState = NovaState.thinking;
        _showNova = true;
      });
      _slideController.forward(from: 0);
      _startTimer();
    } else {
      debugPrint('[QUIZ] _next: last question, calling _finishQuiz');
      await _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    final score = _results.where((r) => r >= 1.0).length;
    final batchCorrect = score;
    final batchWrong = _results.where((r) => r < 1.0).length;

    final newPoints = _pointsPerQuestion.length > _previouslyAppliedCount
        ? _pointsPerQuestion.sublist(_previouslyAppliedCount).fold<int>(0, (a, b) => a + b)
        : 0;
    final newResults = _results.length > _previouslyAppliedCount
        ? _results.sublist(_previouslyAppliedCount)
        : <double>[];
    final newScore = newResults.where((r) => r >= 1.0).length;
    final newTime = _timesUsed.length > _previouslyAppliedCount
        ? _timesUsed.sublist(_previouslyAppliedCount).fold<int>(0, (a, b) => a + b)
        : 0;

    final correctIds = <String>[];
    int wrongCount = 0;
    for (int i = _previouslyAppliedCount; i < _results.length; i++) {
      if (_results[i] >= 1.0) {
        correctIds.add(widget.questions[i].id);
      } else {
        wrongCount++;
      }
    }

    if (!widget.isGuest) {
      final userId = AuthService().currentUser?.uid;
      debugPrint('[QUIZ] _finishQuiz: isGuest=${widget.isGuest} userId=$userId');
      if (userId != null) {
        debugPrint('[QUIZ] _finishQuiz: advancing batch position for ${widget.subject.id} chapter=${widget.quizChapter} batchSize=${widget.questions.length}');
        final newPos = await FirestoreService().advanceBatchPosition(
          userId: userId,
          subjectId: widget.subject.id,
          chapter: widget.quizChapter ?? '',
          batchSizeCompleted: widget.questions.length,
        );
        debugPrint('[QUIZ] _finishQuiz: new position=$newPos');

        await FirestoreService().finalizeQuiz(
          userId: userId,
          subjectId: widget.subject.id,
          chapter: widget.quizChapter ?? '',
          pointsEarned: newPoints,
          correctAnswers: newScore,
          timeUsed: newTime,
          score: score,
          totalQuestions: widget.questions.length,
          completedQuestionIds: correctIds,
          wrongAnswers: wrongCount,
        );
      }
    }

    if (!mounted) return;

    // Pop back to HomeScreen with batch result data
    Navigator.of(context, rootNavigator: true).pop<Map<String, dynamic>>({
      'batchScore': score,
      'batchCorrect': batchCorrect,
      'batchWrong': batchWrong,
      'batchTotal': widget.questions.length,
      'pointsEarned': newPoints,
    });
  }

  Future<bool> _onExit() async {
    // Always save checkpoint when exiting mid-quiz
    await _saveCheckpoint();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.questions[_currentIndex];
    final progress = (_currentIndex + 1) / widget.questions.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _onExit()) {
          if (mounted) navigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _QuizHeader(
                progress:    progress,
                secondsLeft: _secondsLeft,
                maxSeconds:  _maxSeconds,
                current:     _currentIndex,
                total:       widget.questions.length,
                color:       widget.subject.color,
                quizMode:    widget.quizMode,
                onClose: () async {
                  final navigator = Navigator.of(context);
                  if (await _onExit() && mounted) navigator.pop();
                },
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                  child: Column(
                    children: [
                      _NovaReaction(
                        state: _novaState,
                        submitted: _submitted,
                        messageKey: _lastMessageKey,
                        visible: _showNova,
                        onDismiss: () => setState(() => _showNova = false),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _QuestionCard(
                        question: question,
                        subjectColor: widget.subject.color,
                        index: _currentIndex + 1,
                        total: widget.questions.length,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      ...List.generate(question.options.length, (i) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _OptionTile(
                            letter: String.fromCharCode(65 + i),
                            text:   question.options[i],
                            state:  _optionState(i, question),
                            locked: _submitted,
                            onTap:  _submitted ? null : () => _toggleOption(i),
                          ),
                        );
                      }),
                      if (_submitted)
                        _FeedbackPanel(
                          messageKey: _lastMessageKey,
                          explanation: question.explanation,
                          correctIndexes: question.correctIndexes,
                          options: question.options,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: _submitted
                ? AppPrimaryButton(
                    label: _currentIndex == widget.questions.length - 1
                        ? 'See Results'
                        : 'Next Question',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _next,
                  )
                : AppPrimaryButton(
                    label: 'Check Answer',
                    icon: Icons.check_rounded,
                    onPressed: _selectedIndexes.isEmpty ? null : _submit,
                  ),
          ),
        ),
      ),
    );
  }

  _OptionState _optionState(int i, Question q) {
    final isPicked    = _selectedIndexes.contains(i);
    final isCorrect   = q.correctIndexes.contains(i);
    if (!_submitted) {
      return isPicked ? _OptionState.selected : _OptionState.idle;
    }
    if (isCorrect) return _OptionState.correct;
    if (isPicked && !isCorrect) return _OptionState.wrong;
    return _OptionState.dimmed;
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  HEADER
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _QuizHeader extends StatelessWidget {
  final double progress;
  final int secondsLeft;
  final int maxSeconds;
  final int current;
  final int total;
  final Color color;
  final QuizMode? quizMode;
  final VoidCallback onClose;

  const _QuizHeader({
    required this.progress,
    required this.secondsLeft,
    required this.maxSeconds,
    required this.current,
    required this.total,
    required this.color,
    required this.onClose,
    this.quizMode,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        children: [
          Row(
            children: [
              _CircleIcon(icon: Icons.close_rounded, onTap: onClose),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  child: Stack(
                    children: [
                      Container(
                        height: 10,
                        color: AppColors.surfaceAlt,
                      ),
                      AnimatedFractionallySizedBox(
                        duration: AppSpacing.durNormal,
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: Container(
                          height: 10,
                          decoration: const BoxDecoration(
                            gradient: AppColors.brandGradient,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 14,
                        color: AppColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      '${secondsLeft}s',
                      style: AppTextStyles.caption.copyWith(
                        color: secondsLeft <= 5
                            ? AppColors.error
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Question $current of $total',
                style: AppTextStyles.label,
              ),
              if (quizMode != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.purple50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    quizMode!.label,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.purple700,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 1,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(icon, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  MASCOT REACTION
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _NovaReaction extends StatelessWidget {
  final NovaState state;
  final bool submitted;
  final String? messageKey;
  final bool visible;
  final VoidCallback onDismiss;

  const _NovaReaction({
    required this.state,
    required this.submitted,
    required this.messageKey,
    required this.visible,
    required this.onDismiss,
  });

  String get _bubbleText {
    if (!submitted) return "Take your time, you've got this!";
    switch (messageKey) {
      case 'correct':
        return "Brilliant! That's exactly right!";
      case 'partial':
        return "Almost! You're on the right track.";
      case 'wrong':
        return "No worries â€” let's learn from this one.";
      default:
        return "Take your time, you've got this!";
    }
  }

  Color get _accent {
    if (!submitted) return AppColors.purple700;
    switch (messageKey) {
      case 'correct':
        return AppColors.success;
      case 'partial':
        return AppColors.warning;
      case 'wrong':
        return AppColors.error;
      default:
        return AppColors.purple700;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return AnimatedSize(
      duration: AppSpacing.durNormal,
      curve: Curves.easeOutCubic,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        elevation: 1,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: ProfessorNovaWidget(
                size: 64,
                state: state,
                glowColor: _accent,
                enableFloat: false,
                enableGlow: false,
                animateOnAppear: false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _bubbleText,
                  style: AppTextStyles.bodyBold,
                ),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              onTap: onDismiss,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded,
                    size: 16, color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  QUESTION CARD â€” white card with purple accent border
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _QuestionCard extends StatelessWidget {
  final Question question;
  final Color subjectColor;
  final int index;
  final int total;

  const _QuestionCard({
    required this.question,
    required this.subjectColor,
    required this.index,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      elevation: 2,
      border: Border.all(color: AppColors.purple200, width: 1.4),
      child: Text(
        question.text,
        style: AppTextStyles.h3.copyWith(fontSize: 18, height: 1.4),
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  OPTION TILE â€” large touch target, smooth state animations
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
enum _OptionState { idle, selected, correct, wrong, dimmed }

class _OptionTile extends StatelessWidget {
  final String letter;
  final String text;
  final _OptionState state;
  final bool locked;
  final VoidCallback? onTap;

  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.locked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, border, iconColor, badgeColor, badgeFg) = switch (state) {
      _OptionState.idle     => (
          AppColors.surface, AppColors.border, AppColors.textMuted,
          AppColors.surfaceAlt, AppColors.textSecondary
        ),
      _OptionState.selected => (
          AppColors.purple50, AppColors.purple600, AppColors.purple700,
          AppColors.purple600, Colors.white
        ),
      _OptionState.correct  => (
          AppColors.correctSoft, AppColors.success, AppColors.success,
          AppColors.success, Colors.white
        ),
      _OptionState.wrong    => (
          AppColors.errorLight, AppColors.error, AppColors.error,
          AppColors.error, Colors.white
        ),
      _OptionState.dimmed   => (
          AppColors.surface, AppColors.border, AppColors.textMuted,
          AppColors.surfaceAlt, AppColors.textMuted
        ),
    };

    final icon = switch (state) {
      _OptionState.correct => Icons.check_rounded,
      _OptionState.wrong   => Icons.close_rounded,
      _                    => null,
    };

    return AnimatedContainer(
      duration: AppSpacing.durNormal,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: border,
          width: state == _OptionState.selected ? 2 : 1,
        ),
        boxShadow: state == _OptionState.selected
            ? [
                BoxShadow(
                  color: AppColors.purple600.withValues(alpha: 0.15),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : AppColors.shadowSm,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: AppSpacing.durNormal,
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: state == _OptionState.correct ||
                            state == _OptionState.wrong
                        ? Icon(icon, size: 22, color: badgeFg)
                        : Text(
                            letter,
                            style: AppTextStyles.subheading.copyWith(
                              color: badgeFg,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    text,
                    style: AppTextStyles.bodyBold.copyWith(
                      color: state == _OptionState.dimmed
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
//  FEEDBACK PANEL â€” expandable beautiful card
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class _FeedbackPanel extends StatelessWidget {
  final String? messageKey;
  final String explanation;
  final List<int> correctIndexes;
  final List<String> options;

  const _FeedbackPanel({
    required this.messageKey,
    required this.explanation,
    required this.correctIndexes,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    final (color, icon, title) = switch (messageKey) {
      'correct' => (
          AppColors.success, Icons.celebration_rounded, 'Correct!'
        ),
      'partial' => (
          AppColors.warning, Icons.info_rounded, 'Almost there'
        ),
      'wrong'   => (
          AppColors.error, Icons.refresh_rounded, 'Not quite'
        ),
      _         => (
          AppColors.purple600, Icons.info_rounded, ''
        ),
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppSpacing.durNormal,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 12),
          child: child,
        ),
      ),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: color.withValues(alpha: 0.3)),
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
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.subheading.copyWith(
                      color: color,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            if (explanation.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(explanation, style: AppTextStyles.bodyLarge),
            ],
            if (correctIndexes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final idx in correctIndexes)
                    AppChip(
                      label: '${String.fromCharCode(65 + idx)} Â· '
                          '${options[idx]}',
                      color: AppColors.success,
                      background: AppColors.successLight,
                      icon: Icons.check_rounded,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}