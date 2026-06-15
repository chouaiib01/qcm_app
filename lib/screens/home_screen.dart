import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../constants/app_theme.dart';
import '../models/subject.dart';
import '../models/student.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../widgets/level_bar.dart';
import '../widgets/subject_card.dart';
import 'quiz_screen.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';
import 'profile_screen.dart';
import 'progress_screen.dart';
import 'leaderboard_screen.dart';
import 'subscription_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool isGuest;
  const HomeScreen({super.key, required this.isGuest});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _firestoreService = FirestoreService();
  final _authService      = AuthService();

  List<Subject> _subjects  = [];
  Student?      _student;
  bool          _isLoading = true;
  bool          _isOffline = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    // Check connectivity for free users
    if (!widget.isGuest && _student?.isFree == true ||
        widget.isGuest) {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity == ConnectivityResult.none) {
        setState(() {
          _isOffline = true;
          _isLoading = false;
        });
        return;
      }
    }

    // Enable offline for paid users
    if (!widget.isGuest) {
      final user = _authService.currentUser;
      if (user != null) {
        final student =
            await _firestoreService.getStudent(user.uid);
        if (student != null && student.isPaid) {
          _firestoreService.enableOfflineSupport();
        }

        // Get subjects filtered by plan
        final subjects = await _firestoreService
            .getSubjectsForPlan(student?.plan ?? 'free');

        setState(() {
          _subjects  = subjects;
          _student   = student;
          _isLoading = false;
          _isOffline = false;
        });
        return;
      }
    }

    // Guest → only free subjects
    final subjects =
        await _firestoreService.getSubjectsForPlan('free');
    setState(() {
      _subjects  = subjects;
      _isLoading = false;
      _isOffline = false;
    });
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => const WelcomeScreen()));
  }

  void _goToLogin() {
    Navigator.push(context,
            MaterialPageRoute(builder: (_) => const LoginScreen()))
        .then((_) => _loadData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(
                color: AppTheme.correct))
            : _isOffline
                ? _buildOfflineScreen()
                : RefreshIndicator(
                    onRefresh: _loadData,
                    color: AppTheme.correct,
                    child: SingleChildScrollView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [

                          // ── Header ────────────────────
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text('QuizLearn',
                                      style: AppTheme.heading),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.isGuest
                                        ? 'Browsing as guest 👋'
                                        : 'Welcome back, ${_student?.firstName.isNotEmpty == true ? _student!.firstName : ''}! 👋',
                                    style: AppTheme.body,
                                  ),
                                ],
                              ),
                              if (widget.isGuest)
                                GestureDetector(
                                  onTap: _goToLogin,
                                  child: _GuestBadge(),
                                )
                              else if (_student != null)
                                _ProfileMenu(
                                  onLogout: _logout,
                                  student: _student!,
                                ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // ── Guest banner ───────────────
                          if (widget.isGuest) ...[
                            _GuestBanner(onLogin: _goToLogin),
                            const SizedBox(height: 20),
                          ],

                          // ── Plan badge ─────────────────
                          if (!widget.isGuest &&
                              _student != null) ...[
                            _PlanBadge(student: _student!),
                            const SizedBox(height: 16),
                          ],

                          // ── Level bar ──────────────────
                          if (!widget.isGuest &&
                              _student != null &&
                              _student!.isPaid) ...[
                            LevelBar(student: _student!),
                            const SizedBox(height: 20),
                          ],

                          // ── Quick actions ──────────────
                          if (!widget.isGuest &&
                              _student != null &&
                              _student!.isPaid) ...[
                            _QuickActionButton(
                              icon:  Icons.bar_chart,
                              label: 'View My Progress',
                              color: AppTheme.correct,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProgressScreen(
                                    student:  _student!,
                                    subjects: _subjects,
                                  ),
                                ),
                              ).then((_) => _loadData()),
                            ),
                            const SizedBox(height: 12),
                            _QuickActionButton(
                              icon:  Icons.emoji_events,
                              label: 'Leaderboard',
                              color: AppTheme.points,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LeaderboardScreen(
                                    currentStudent: _student,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // ── Subscription button ────────
                          _QuickActionButton(
                            icon: Icons.workspace_premium,
                            label: widget.isGuest
                                ? 'View Subscription Plans'
                                : '${_student?.planIcon ?? '🆓'}  ${_student?.planName ?? 'Free'} — Upgrade Plan',
                            color: AppTheme.points,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SubscriptionScreen(
                                  student: _student,
                                  isGuest: widget.isGuest,
                                ),
                              ),
                            ).then((_) => _loadData()),
                          ),
                          const SizedBox(height: 28),

                          // ── Subjects ───────────────────
                          Text('CHOOSE A SUBJECT',
                              style: AppTheme.label),
                          const SizedBox(height: 14),

                          _subjects.isEmpty
                              ? Center(
                                  child: Column(
                                    children: [
                                      const Text('📚',
                                          style: TextStyle(
                                              fontSize: 48)),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'No subjects available\nfor your plan yet.',
                                        textAlign:
                                            TextAlign.center,
                                        style: TextStyle(
                                            color:
                                                AppTheme.textMuted),
                                      ),
                                      const SizedBox(height: 16),
                                      GestureDetector(
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                SubscriptionScreen(
                                              student: _student,
                                              isGuest:
                                                  widget.isGuest,
                                            ),
                                          ),
                                        ).then(
                                            (_) => _loadData()),
                                        child: Container(
                                          padding: const EdgeInsets
                                              .symmetric(
                                              horizontal: 20,
                                              vertical: 12),
                                          decoration: BoxDecoration(
                                            color: AppTheme.correct
                                                .withOpacity(0.15),
                                            borderRadius:
                                                BorderRadius.circular(
                                                    99),
                                            border: Border.all(
                                                color: AppTheme
                                                    .correct),
                                          ),
                                          child: const Text(
                                            'Upgrade Plan →',
                                            style: TextStyle(
                                              color: AppTheme.correct,
                                              fontWeight:
                                                  FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : GridView.builder(
                                  shrinkWrap: true,
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.9,
                                  ),
                                  itemCount: _subjects.length,
                                  itemBuilder: (context, index) {
                                    final subject =
                                        _subjects[index];
                                    return SubjectCard(
                                      subject: subject,
                                      questionCount: 5,
                                      onTap: () async {
                                        final questions =
                                            await _firestoreService
                                                .getQuestions(
                                                    subject.id);
                                        if (!mounted) return;

                                        final student = _student ??
                                            Student(
                                              id:    'guest',
                                              email: 'guest',
                                            );

                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                QuizScreen(
                                              subject:   subject,
                                              questions: questions,
                                              student:   student,
                                              isGuest:
                                                  widget.isGuest,
                                            ),
                                          ),
                                        ).then(
                                            (_) => _loadData());
                                      },
                                    );
                                  },
                                ),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  // ── Offline Screen ────────────────────────────────
  Widget _buildOfflineScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📡',
                style: TextStyle(fontSize: 64)),
            const SizedBox(height: 20),
            Text('No Internet Connection',
                style: AppTheme.heading.copyWith(fontSize: 20)),
            const SizedBox(height: 12),
            const Text(
              'Your current plan requires an internet connection to access the app.\n\nUpgrade to Basic, Advanced or Premium for offline access!',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                  height: 1.6),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _loadData,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.correct,
                foregroundColor: AppTheme.background,
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Try Again',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Plan Badge ────────────────────────────────────
class _PlanBadge extends StatelessWidget {
  final Student student;
  const _PlanBadge({required this.student});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        children: [
          Text(student.planIcon,
              style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Text('${student.planName} Plan',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              )),
          const Spacer(),
          if (student.isFree) ...[
            const Text('❤️ ❤️ ❤️ ❤️ ❤️',
                style: TextStyle(fontSize: 13)),
          ],
        ],
      ),
    );
  }
}

// ── Quick Action Button ───────────────────────────
class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  )),
            ),
            const Icon(Icons.arrow_forward_ios,
                color: AppTheme.textMuted, size: 14),
          ],
        ),
      ),
    );
  }
}

// ── Guest Badge ───────────────────────────────────
class _GuestBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person_outline,
              color: AppTheme.textMuted, size: 16),
          SizedBox(width: 6),
          Text('Login',
              style: TextStyle(
                color: AppTheme.correct,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              )),
        ],
      ),
    );
  }
}

// ── Profile Menu ──────────────────────────────────
class _ProfileMenu extends StatelessWidget {
  final VoidCallback onLogout;
  final Student student;

  const _ProfileMenu({
    required this.onLogout,
    required this.student,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ProfileScreen(student: student)),
      ),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.correct.withOpacity(0.15),
          shape: BoxShape.circle,
          border: Border.all(
              color: AppTheme.correct.withOpacity(0.5)),
        ),
        child: Center(
          child: Text(
            student.initials,
            style: const TextStyle(
              color: AppTheme.correct,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Guest Banner ──────────────────────────────────
class _GuestBanner extends StatelessWidget {
  final VoidCallback onLogin;
  const _GuestBanner({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.correct.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppTheme.correct.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline,
              color: AppTheme.correct, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Login to save your progress & earn points',
              style: TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13),
            ),
          ),
          GestureDetector(
            onTap: onLogin,
            child: const Text('Login',
                style: TextStyle(
                  color: AppTheme.correct,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                )),
          ),
        ],
      ),
    );
  }
}