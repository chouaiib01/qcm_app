import 'package:flutter/material.dart';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../theme/app_theme.dart';
import '../models/subject.dart';
import '../services/ad_quota_service.dart';
import '../services/admob_service.dart';
import '../services/ad_enforcement_service.dart';
import '../models/question.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../widgets/staggered_entry.dart';
import '../widgets/premium_bottom_nav_bar.dart';
import 'quiz_screen.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';
import 'profile_screen.dart';
import '../models/quiz_mode.dart';
import 'subject_detail_screen.dart';
import 'batch_results_screen.dart';
import '../widgets/professor_nova_widget.dart';

class HomeScreen extends StatefulWidget {
  final bool isGuest;
  const HomeScreen({super.key, required this.isGuest});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  List<Subject> _subjects = [];
  Student? _student;
  bool _isLoading = true;
  bool _isOffline = false;
  bool _isOnline = true;
  int _navIndex = 0;

  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  late final List<GlobalKey<NavigatorState>> _navKeys;

  @override
  void initState() {
    super.initState();
    _navKeys = List.generate(4, (_) => GlobalKey<NavigatorState>());
    _loadData();
    _entry.forward();
  }

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    Student? student;
    if (!widget.isGuest) {
      final user = _authService.currentUser;
      if (user != null) {
        try {
          student = await _firestoreService.getStudent(user.uid);
        } catch (_) {
          student = null;
        }
      }
    }

    final connectivityResult = await Connectivity().checkConnectivity();
    final isOnline = !connectivityResult.contains(ConnectivityResult.none);
    final requiresInternet = widget.isGuest;

    if (requiresInternet && !isOnline) {
      setState(() {
        _isOffline = true;
        _isLoading = false;
      });
      return;
    }

    List<Subject> subjects = [];
    try {
      subjects = await _firestoreService.getSubjects();
    } catch (_) {
      subjects = [];
    }

    if (subjects.isNotEmpty) {
      try {
        await _firestoreService.loadQuestionCounts(subjects);
      } catch (e) {
        debugPrint('Error loading question counts: $e');
      }
    }

    setState(() {
      _subjects = subjects;
      _student = student;
      _isLoading = false;
      _isOffline = false;
      _isOnline = isOnline;
    });

    // Returning to the Home screen is a good moment to consider an auto ad.
    unawaited(AdEnforcementService.instance.onInteraction(AdTrigger.homeResumed));

  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  void _goToLogin() {
    setState(() => _navIndex = 0);
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    ).then((_) => _loadData());
  }

  Future<void> _onAutoAdResult() async {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _openSubject(Subject subject) async {
    if (!mounted) return;
    // Natural transition moment - let the enforcement service decide
    // whether to serve a rewarded ad here.
    unawaited(AdEnforcementService.instance
        .onInteraction(AdTrigger.subjectOpened)
        .then((shown) { if (shown) _onAutoAdResult(); }));

    // Load chapters and chapter progress in parallel
    final results = await Future.wait([
      _firestoreService.getChapters(subject.id),
      if (!widget.isGuest)
        _firestoreService.getChapterProgress(subject.id, _authService.currentUser?.uid ?? ''),
    ]);
    if (!mounted) return;
    final chapters = results[0] as List<String>;

    Map<String, List<int>>? chapterProgress;
    if (!widget.isGuest) {
      chapterProgress = results[1] as Map<String, List<int>>?;
    }

    final selectedChapter = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        builder: (_) => SubjectDetailScreen(
          subject: subject,
          chapters: chapters,
          totalQuestionCount: subject.questionCount,
          chapterProgress: chapterProgress,
        ),
      ),
    );

    if (selectedChapter == null) return; // user pressed back
    if (!mounted) return;

    debugPrint('[DEBUG home] selectedChapter="$selectedChapter" subject="${subject.id}" name="${subject.name}"');

    // Random All is the only special card on the subject detail screen.
    // Every other entry is a dynamic chapter inside the subject.
    final isRandomAll = selectedChapter == SubjectDetailScreen.randomAllKey;

    // Clear stale active quiz for Random All so the user starts fresh.
    if (!widget.isGuest && isRandomAll) {
      final userId = _authService.currentUser?.uid;
      if (userId != null) {
        await _firestoreService.clearActiveQuiz(userId);
      }
    }

    final student = _student ?? Student(id: 'guest', email: 'guest');
    final quizMode = isRandomAll ? QuizMode.random : QuizMode.perChapter;
    final chapter = isRandomAll ? '' : selectedChapter;

    // Batch loop: load 10 questions → quiz → batch results → continue/leave
    bool continueLearning = true;
    int localCompleted = 0;
    int totalQuestions = 0;
    while (continueLearning) {
      if (!mounted) return;

      // Load a batch of 10 questions
      final batchResult = widget.isGuest
          ? await _loadGuestBatch(subject, selectedChapter, isRandomAll)
          : await _firestoreService.getQuestionBatch(
              userId: _authService.currentUser?.uid ?? '',
              subjectId: subject.id,
              chapter: chapter,
              isSpecialCard: isRandomAll,
              // For per-chapter selection, read from that chapter's
              // subcollection (subjects/{id}/{chapter}/questions).
              // For Random All, leave it empty so all chapters are unioned.
              specialSubcollection: isRandomAll ? '' : selectedChapter,
            );

      if (batchResult.questions.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('No questions available for ${subject.name}.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      // Use total from first batch, keep it consistent
      if (totalQuestions == 0) totalQuestions = batchResult.total;
      if (!mounted) return;

      // Natural moment for enforcement to consider showing a rewarded ad.
      // Fire-and-forget; the service decides cooldown/quota/trigger logic.
      unawaited(AdEnforcementService.instance
          .onInteraction(AdTrigger.quizStarted));

      // Push QuizScreen — it pops with batch data when done
      final batchData = await Navigator.of(context, rootNavigator: true).push<Map<String, dynamic>>(
        MaterialPageRoute(
          builder: (_) => QuizScreen(
            subject: subject,
            questions: batchResult.questions,
            student: student,
            isGuest: widget.isGuest,
            quizMode: quizMode,
            quizChapter: chapter,
          ),
        ),
      );

      if (!mounted) return;
      if (batchData == null) {
        // User pressed back during quiz
        await _loadData();
        return;
      }

      // Increment local counter immediately — always correct
      localCompleted += batchResult.questions.length;
      final remaining = (totalQuestions - localCompleted).clamp(0, totalQuestions);

      debugPrint('[HOME] batch done: localCompleted=$localCompleted total=$totalQuestions remaining=$remaining');

      // Natural post-quiz enforcement moment.
      unawaited(AdEnforcementService.instance
          .onInteraction(AdTrigger.quizCompleted));

      // Show BatchResultsScreen
      final shouldContinue = await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(
          builder: (_) => BatchResultsScreen(
            subject: subject,
            batchScore: batchData['batchScore'] as int? ?? 0,
            batchCorrect: batchData['batchCorrect'] as int? ?? 0,
            batchWrong: batchData['batchWrong'] as int? ?? 0,
            batchTotal: batchData['batchTotal'] as int? ?? batchResult.questions.length,
            pointsEarned: batchData['pointsEarned'] as int? ?? 0,
            totalCompleted: localCompleted,
            totalQuestions: totalQuestions,
            remainingQuestions: remaining,
            student: student,
            isGuest: widget.isGuest,
          ),
        ),
      );

      continueLearning = shouldContinue == true;

      if (!continueLearning) {
        await _loadData();
        return;
      }
    }
  }

  /// Load a batch for guest users (no saved order, simple shuffle)
  Future<({List<Question> questions, int total, int completed, int remaining})> _loadGuestBatch(
    Subject subject, String selectedChapter, bool isRandomAll,
  ) async {
    try {
      // Synthetic subjects (homme/femme) read from their root collection.
      List<Question> allQuestions;
      if (subject.id == 'homme') {
        allQuestions = await _firestoreService.getHommeQuestions(subject.id);
      } else if (subject.id == 'femme') {
        allQuestions = await _firestoreService.getFemmeQuestions(subject.id);
      } else if (isRandomAll) {
        allQuestions = await _firestoreService.getQuestions(subject.id);
      } else {
        // Per-chapter: read just that chapter's subcollection.
        allQuestions = await _firestoreService.getQuestionsForChapter(
          subject.id,
          selectedChapter,
        );
      }

      allQuestions.shuffle();
      final batch = allQuestions.take(10).toList();
      return (
        questions: batch,
        total: allQuestions.length,
        completed: 0,
        remaining: (allQuestions.length - batch.length).clamp(0, allQuestions.length),
      );
    } catch (e) {
      debugPrint('[DEBUG _loadGuestBatch] error: $e');
      return (questions: <Question>[], total: 0, completed: 0, remaining: 0);
    }
  }

  void _onNavTap(int index) {
    if (index == _navIndex) {
      // Same tab — pop to root of this tab's navigator
      _navKeys[index].currentState?.popUntil((route) => route.isFirst);
      return;
    }

    // Auth gating
    if ((index == 1 || index == 3) && (widget.isGuest || _student == null)) {
      _goToLogin();
      return;
    }

    setState(() => _navIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final items = const [
      PremiumNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
      PremiumNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _navIndex,
        children: [
          // ── Tab 0: Home ───────────────────────────────
          Navigator(
            key: _navKeys[0],
            pages: [
              MaterialPage(
                child: _isLoading
                    ? const _LoadingState()
                    : _isOffline
                        ? _OfflineState(onRetry: _loadData)
                        : FadeTransition(
                            opacity: _entry,
                            child: _HomeContent(
                              isGuest: widget.isGuest,
                              isOnline: _isOnline,
                              student: _student,
                              subjects: _subjects,
                              onRefresh: _loadData,
                              onLogin: _goToLogin,
                              onLogout: _logout,
                              onOpenSubject: _openSubject,
                            ),
                          ),
              ),
            ],
            onDidRemovePage: (page) {},
          ),


          // ── Tab 3: Profile ────────────────────────────
          Navigator(
            key: _navKeys[3],
            pages: _student != null
                ? [
                    MaterialPage(
                      child: ProfileScreen(student: _student!),
                    ),
                  ]
                : [
                    const MaterialPage(child: SizedBox.shrink()),
                  ],
            onDidRemovePage: (page) {},
          ),
        ],
      ),
      bottomNavigationBar: _isLoading || _isOffline
          ? null
          : PremiumBottomNavBar(
              currentIndex: _navIndex,
              onTap: _onNavTap,
              items: items,
            ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════════
//  HOME CONTENT — redesigned minimal layout
// ════════════════════════════════════════════════════════════════════════════════

class _HomeContent extends StatefulWidget {
  final bool isGuest;
  final bool isOnline;
  final Student? student;
  final List<Subject> subjects;
  final Future<void> Function() onRefresh;
  final VoidCallback onLogin;
  final VoidCallback onLogout;
  final void Function(Subject) onOpenSubject;

  const _HomeContent({
    required this.isGuest,
    required this.isOnline,
    required this.student,
    required this.subjects,
    required this.onRefresh,
    required this.onLogin,
    required this.onLogout,
    required this.onOpenSubject,
  });

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  void _refreshAds() { if (mounted) setState(() {}); }

  String get _firstName {
    if (widget.isGuest) return 'Student';
    final f = widget.student?.firstName ?? '';
    if (f.isNotEmpty) return f;
    return widget.student?.email.split('@').first ?? 'Student';
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String get _motivation {
    if (widget.isGuest) return 'Sign in to track your progress!';
    final q = widget.student?.quizzesTaken ?? 0;
    if (q == 0) return 'Ready to take your first quiz?';
    if (q < 5) return 'Great start - keep going!';
    return 'You are on a roll today!';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: Colors.white,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            _HeroSection(
              firstName: _firstName,
              greeting: _greeting,
              motivation: _motivation,
              student: s,
              isGuest: widget.isGuest,
              onLogin: widget.onLogin,
            ),            _DailyAdCard(onChanged: _refreshAds),

            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  if (!widget.isOnline && !widget.isGuest) const _OfflineBanner(),
                  if (widget.isGuest) _GuestBanner(onLogin: widget.onLogin),
                ],
              ),
            ),
            const SizedBox(height: 8),
            StaggeredEntry(
              delayMs: 400,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _SubjectsSection(
                  subjects: widget.subjects,
                  student: s,
                  subjectProgress: s?.subjectProgress ?? const {},
                  onTap: widget.onOpenSubject,
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}


// ════════════════════════════════════════════════════════════════════════════════
//  HERO SECTION — purple gradient header with Nova, greeting & stats
// ════════════════════════════════════════════════════════════════════════════════
class _HeroSection extends StatelessWidget {
  final String firstName;
  final String greeting;
  final String motivation;
  final Student? student;
  final bool isGuest;
  final VoidCallback onLogin;

  const _HeroSection({
    required this.firstName,
    required this.greeting,
    required this.motivation,
    required this.student,
    required this.isGuest,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // ── Curved purple gradient background ──
        ClipPath(
          clipper: _HeroCurveClipper(),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF7C3AED), Color(0xFF5B21B6), Color(0xFF3B0A8C)],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // ── Top row: Q logo + name ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text(
                              'Q',
                              style: TextStyle(
                                color: Color(0xFF7C3AED),
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'QCM',
                          style: AppTextStyles.subheading.copyWith(
                            color: Colors.white,
                            fontSize: 17,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        if (isGuest)
                          GestureDetector(
                            onTap: onLogin,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.login_rounded,
                                      size: 14, color: Colors.white),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Sign In',
                                    style: AppTextStyles.caption.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ── Greeting ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '$greeting, $firstName 👋',
                        style: AppTextStyles.displayMedium.copyWith(
                          color: Colors.white,
                          fontSize: 26,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        motivation,
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ── Nova mascot (bigger) ──
                  StaggeredEntry(
                    delayMs: 150,
                    child: SizedBox(
                      height: 210,
                      child: ProfessorNovaWidget(
                        size: 220,
                        enableFloat: true,
                        enableGlow: true,
                        glowColor: Colors.white,
                        animateOnAppear: true,
                        state: NovaState.happy,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ── Motivational line ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      student != null && student!.firstName.isNotEmpty
                          ? 'Keep shining, ${student!.firstName}! ✨'
                          : 'Your learning journey starts here 📚',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h2.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        height: 1.3,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      student != null && student!.quizzesTaken > 0
                          ? '${student!.quizzesTaken} quiz${student!.quizzesTaken > 1 ? 'zes' : ''} done — you\'re on fire! 🔥'
                          : 'Pick a subject below and get started!',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Space at bottom for stats overlap ──
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ),

        // ── Stats card overlapping the curved bottom ──
        Positioned(
          bottom: 0,
          left: 20,
          right: 20,
          child: _HeroStatsCard(student: student),
        ),
      ],
    );
  }
}

// ── Curved clipper for the hero bottom edge ──
class _HeroCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 70);
    path.quadraticBezierTo(
      size.width * 0.3,
      size.height,
      size.width * 0.5,
      size.height - 30,
    );
    path.quadraticBezierTo(
      size.width * 0.7,
      size.height - 60,
      size.width,
      size.height - 20,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ── Floating white stats card at the bottom of the hero ──
class _HeroStatsCard extends StatelessWidget {
  final Student? student;
  const _HeroStatsCard({required this.student});

  @override
  Widget build(BuildContext context) {
    if (student == null) return const SizedBox.shrink();

    final s = student!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _HeroStatItem(
              icon: Icons.auto_awesome_rounded,
              label: 'Level',
              value: '${s.levelIcon} Lv${s.level}',
              gradient: const [Color(0xFF7C3AED), Color(0xFFA855F7)],
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: AppColors.border,
          ),
          Expanded(
            child: _HeroStatItem(
              icon: Icons.bolt_rounded,
              label: 'XP',
              value: '${s.totalPoints}',
              gradient: const [Color(0xFFF59E0B), Color(0xFFFACC15)],
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: AppColors.border,
          ),
          Expanded(
            child: _HeroStatItem(
              icon: Icons.local_fire_department_rounded,
              label: 'Streak',
              value: '${s.quizzesTaken}d',
              gradient: const [Color(0xFFEF4444), Color(0xFFF87171)],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Individual stat item inside the stats card ──
class _HeroStatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<Color> gradient;

  const _HeroStatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 16),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.subheading.copyWith(
            fontSize: 15,
            height: 1.0,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 10,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════════
//  SUBJECTS SECTION — premium gradient cards
// ════════════════════════════════════════════════════════════════════════════════
class _SubjectsSection extends StatelessWidget {
  final List<Subject> subjects;
  final Map<String, SubjectProgress> subjectProgress;
  final Student? student;
  final void Function(Subject) onTap;

  const _SubjectsSection({
    required this.subjects,
    required this.subjectProgress,
    this.student,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 22,
              decoration: BoxDecoration(
                color: AppColors.purple600,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'MATIÈRES',
              style: AppTextStyles.label.copyWith(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const Spacer(),
            if (subjects.isNotEmpty)
              Text(
                '${subjects.length} disponibles',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        ...List.generate(subjects.length, (i) {
          final s = subjects[i];
          final prog = subjectProgress[s.id];
          return Padding(
            padding: EdgeInsets.only(bottom: i < subjects.length - 1 ? 14 : 0),
            child: _SubjectRowCard(
              subject: s,
              progress: prog,
              questionCount: s.questionCount,
              student: student,
              onTap: () => onTap(s),
            ),
          );
        }),
      ],
    );
  }
}

class _SubjectRowCard extends StatefulWidget {
  final Subject subject;
  final SubjectProgress? progress;
  final int questionCount;
  final Student? student;
  final VoidCallback onTap;

  const _SubjectRowCard({
    required this.subject,
    required this.progress,
    required this.questionCount,
    this.student,
    required this.onTap,
  });

  @override
  State<_SubjectRowCard> createState() => _SubjectRowCardState();
}

class _SubjectRowCardState extends State<_SubjectRowCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subject = widget.subject;
    final completedCount = widget.progress?.completedQuestionIds.length ?? 0;
    final questionCount = widget.questionCount;
    final percent = questionCount > 0
        ? ((completedCount / questionCount) * 100).round().clamp(0, 100)
        : (widget.student != null
            ? widget.student!.subjectProgressPercentage(subject.id)
            : 0);
    final hasQuestions = questionCount > 0;

    // Cool blue → teal gradient (overrides subject.color so every subject
    // shares the same premium palette).
    const base = Color(0xFF0EA5E9);   // sky blue
    const mid = Color(0xFF06B6D4);    // cyan
    const end = Color(0xFF0E7490);    // deep teal

    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.025);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(26),
          splashColor: Colors.white.withValues(alpha: 0.12),
          highlightColor: Colors.white.withValues(alpha: 0.05),
          child: Stack(
            children: [
              // ── Gradient background ─────────────────────────────
              Container(
                height: 132,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [base, mid, end],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: mid.withValues(alpha: 0.45),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Decorative blobs
                    Positioned(
                      top: -30,
                      right: -30,
                      child: Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -50,
                      left: 60,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                    ),
                    // Content
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: Row(
                        children: [
                          // ── Emoji badge ──
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                subject.emoji,
                                style: const TextStyle(fontSize: 36),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // ── Text column ──
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  subject.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    height: 1.15,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    _MiniPill(
                                      icon: Icons.quiz_rounded,
                                      label: hasQuestions
                                          ? '$questionCount questions'
                                          : 'Aucune question',
                                    ),
                                    const SizedBox(width: 6),
                                    if (hasQuestions)
                                      _MiniPill(
                                        icon: percent == 100
                                            ? Icons.verified_rounded
                                            : Icons.timeline_rounded,
                                        label: percent == 100
                                            ? 'Terminé'
                                            : '$percent%',
                                        highlight: percent == 100,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // ── Circular progress ring ──
                          _CircularProgressBadge(
                            fraction: percent / 100,
                            color: Colors.white,
                            trackOpacity: 0.25,
                            size: 56,
                            strokeWidth: 4.5,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small frosted-glass pill used inside the subject card header.
class _MiniPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _MiniPill({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFFBBF24).withValues(alpha: 0.95)
            : Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight
              ? const Color(0xFFFBBF24)
              : Colors.white.withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: highlight ? const Color(0xFF78350F) : Colors.white,
            size: 12,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: highlight ? const Color(0xFF78350F) : Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular progress indicator with animated sweep.
class _CircularProgressBadge extends StatelessWidget {
  final double fraction;
  final Color color;
  final double trackOpacity;
  final double size;
  final double strokeWidth;

  const _CircularProgressBadge({
    required this.fraction,
    required this.color,
    this.trackOpacity = 0.25,
    this.size = 56,
    this.strokeWidth = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Track
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: strokeWidth,
              backgroundColor: Colors.transparent,
              valueColor:
                  AlwaysStoppedAnimation<Color>(color.withValues(alpha: trackOpacity)),
            ),
          ),
          // Progress
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              );
            },
          ),
          // Center label
          Center(
            child: Text(
              '${(fraction * 100).round()}%',
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}



// ════════════════════════════════════════════════════════════════════════════════
//  BANNERS
// ════════════════════════════════════════════════════════════════════════════════
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.cloud_off, color: AppColors.warning, size: 16),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              "Offline mode — your progress will sync once you're back online",
              style: TextStyle(
                color: AppColors.warning,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestBanner extends StatelessWidget {
  final VoidCallback onLogin;
  const _GuestBanner({required this.onLogin});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.purple50,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.purple200),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.purple700, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Sign in to save progress & earn points',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GestureDetector(
            onTap: onLogin,
            child: const Text(
              'Sign In',
              style: TextStyle(
                color: AppColors.purple700,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════════
//  LOADING / OFFLINE STATES
// ════════════════════════════════════════════════════════════════════════════════
class _LoadingState extends StatelessWidget {
  const _LoadingState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              gradient: AppColors.brandGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x4D7C3AED),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: const Center(
              child: Text(
                'Q',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 30,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.purple600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineState extends StatelessWidget {
  final VoidCallback onRetry;
  const _OfflineState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📡', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 20),
          Text('No Internet Connection', style: AppTextStyles.h2),
          const SizedBox(height: 12),
          Text(
            'You need an internet connection to load your subjects and questions. Please reconnect and try again.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyLarge,
          ),
          const SizedBox(height: 28),
          AppPrimaryButton(
            label: 'Try Again',
            icon: Icons.refresh_rounded,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════
//  DAILY AD CARD
// ══════════════════════════════
// ======================================================================
//  DAILY AD CARD - friendly banner shown on the Home screen
// ======================================================================
class _DailyAdCard extends StatefulWidget {
  final VoidCallback onChanged;
  const _DailyAdCard({required this.onChanged});
  @override
  State<_DailyAdCard> createState() => _DailyAdCardState();
}

class _DailyAdCardState extends State<_DailyAdCard> {
  bool _watching = false;

  Future<void> _watchAd() async {
    if (_watching) return;
    setState(() => _watching = true);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await AdEnforcementService.instance.showManualAd();
    if (!mounted) return;
    if (ok) {
      await AdQuotaService.instance.recordAdWatched();
      unawaited(AdmobService.instance.preload());
      widget.onChanged();
      if (AdQuotaService.instance.isCompleteToday) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Daily quota complete - enjoy an ad-free day!'),
            backgroundColor: AppColors.purple700,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('Couldnt load an ad right now. Please try again in a moment.')),
      );
    }
    if (mounted) setState(() => _watching = false);
  }

  @override
  Widget build(BuildContext context) {
    final q = AdQuotaService.instance;
    final done = q.isCompleteToday;
    final pct = q.progress;
    final watched = q.adsWatchedToday;

    final String headline;
    final String subtitle;
    final String ctaLabel;
    if (done) {
      headline = 'You are all set for today!';
      subtitle = 'Thank you for supporting the app.';
      ctaLabel = 'Watched ' + watched.toString() + ' of ' + AdQuotaService.dailyTarget.toString() + ' today';
    } else if (watched == 0) {
      headline = 'Watch your first ad of the day';
      subtitle = 'Get the full experience and unlock the rest of the day.';
      ctaLabel = 'Watch first ad';
    } else {
      headline = 'One more to go!';
      subtitle = 'Watch one final ad to enjoy an ad-free day.';
      ctaLabel = 'Watch last ad';
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: done
              ? const [Color(0xFF059669), Color(0xFF10B981)]
              : const [Color(0xFF7C3AED), Color(0xFF4338CA)],
        ),
        boxShadow: [
          BoxShadow(
            color: (done ? const Color(0xFF10B981) : AppColors.purple700).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              done ? Icons.check_circle_rounded : Icons.play_circle_filled_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(headline, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800, height: 1.2)),
                const SizedBox(height: 6),
                Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(watched.toString() + ' of ' + AdQuotaService.dailyTarget.toString() + ' watched today', style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 11, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: Colors.white.withValues(alpha: 0.25),
                          valueColor: const AlwaysStoppedAnimation(Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (done)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.verified_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 6),
                      Text('No more ads today', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _watching ? null : _watchAd,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_watching)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.purple700),
                                )
                              else
                                const Icon(Icons.play_circle_filled_rounded, color: AppColors.purple700, size: 20),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  ctaLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.purple700,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
