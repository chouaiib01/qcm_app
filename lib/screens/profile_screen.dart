import 'dart:convert';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import 'edit_profile_screen.dart';
import 'progress_screen.dart';
import 'welcome_screen.dart';

class ProfileScreen extends StatefulWidget {
  final Student student;
  const ProfileScreen({super.key, required this.student});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Student _student;

  @override
  void initState() {
    super.initState();
    _student = widget.student;
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.push<Student>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(student: _student),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _student = updated);
    }
  }

  void _openSettings() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => _SettingsPage(student: _student),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = _student;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              _ProfileHeader(student: student),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                child: Column(
                  children: [
                    // My Progress — top quick action
                    _QuickActionButton(
                      icon: Icons.bar_chart_rounded,
                      label: 'My Progress',
                      color: const Color(0xFF10B981),
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute(
                            builder: (_) => ProgressScreen(
                              student: student,
                              subjects: const [],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    _StatsGrid(student: student),
                    const SizedBox(height: 24),
                    _XpCard(student: student),
                    const SizedBox(height: 24),
                    _AchievementsSection(student: student),
                    const SizedBox(height: 24),
                    _LevelRoadmap(currentLevel: student.level),
                    const SizedBox(height: 24),
                    _NovaEncouragement(student: student),
                    const SizedBox(height: 24),
                    AppSecondaryButton(
                      label: 'Edit Profile',
                      icon: Icons.edit_rounded,
                      onPressed: _openEditProfile,
                    ),
                    const SizedBox(height: 12),
                    AppSecondaryButton(
                      label: 'Settings',
                      icon: Icons.settings_outlined,
                      onPressed: _openSettings,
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

// ---------------------------------------------------------------------------
//  SETTINGS PAGE
// ---------------------------------------------------------------------------
class _SettingsPage extends StatefulWidget {
  final Student student;
  const _SettingsPage({required this.student});

  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _dailyReminder = false;

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        backgroundColor: AppColors.surface,
        title: Text('Logout?', style: AppTextStyles.subheading),
        content: Text(
          "You'll be signed out of QCM. You can sign back in any time.",
          style: AppTextStyles.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Stay',
                style: AppTextStyles.bodyBold
                    .copyWith(color: AppColors.purple700)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const WelcomeScreen(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text('Settings', style: AppTextStyles.h2),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _AccountCard(student: widget.student),
          const SizedBox(height: AppSpacing.xl),
          const _SectionLabel(label: 'PREFERENCES'),
          _SwitchTile(
            icon: Icons.volume_up_rounded,
            iconColor: AppColors.purple600,
            title: 'Sound effects',
            subtitle: 'Play sounds on correct / wrong answers',
            value: _soundEnabled,
            onChanged: (v) => setState(() => _soundEnabled = v),
          ),
          _SwitchTile(
            icon: Icons.vibration_rounded,
            iconColor: AppColors.purple600,
            title: 'Haptics',
            subtitle: 'Subtle vibration feedback',
            value: _hapticsEnabled,
            onChanged: (v) => setState(() => _hapticsEnabled = v),
          ),
          _SwitchTile(
            icon: Icons.notifications_active_rounded,
            iconColor: AppColors.purple600,
            title: 'Daily reminder',
            subtitle: "We'll nudge you to keep your streak",
            value: _dailyReminder,
            onChanged: (v) => setState(() => _dailyReminder = v),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _SectionLabel(label: 'ABOUT'),
          _SettingsTile(
            icon: Icons.info_outline_rounded,
            iconColor: AppColors.info,
            title: 'About QCM',
            subtitle: 'Version 1.0.0',
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'QCM',
                applicationVersion: '1.0.0',
                applicationLegalese:
                    'A friendly gamified quiz app for students.',
                children: [
                  const SizedBox(height: 12),
                  const Text('Learn, play, and grow with Professor Nova.'),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.xxxl),
          AppSecondaryButton(
            label: 'Logout',
            icon: Icons.logout_rounded,
            color: AppColors.error,
            onPressed: _logout,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final Student student;
  const _AccountCard({required this.student});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xFFDDD6FE)],
              ),
            ),
            child: Center(
              child: Text(
                student.initials.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF5B21B6),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  student.fullName,
                  style: AppTextStyles.subheading.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  student.email,
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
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

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 16,
            decoration: BoxDecoration(
              color: AppColors.purple600,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: AppTextStyles.label),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          style: AppTextStyles.subheading.copyWith(fontSize: 15)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: AppTextStyles.caption),
                      ],
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: AppTextStyles.subheading.copyWith(fontSize: 15)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AppTextStyles.caption),
                  ],
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeTrackColor: AppColors.purple600,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  PROFILE HEADER — curved purple gradient with avatar
// ---------------------------------------------------------------------------
class _ProfileHeader extends StatelessWidget {
  final Student student;
  const _ProfileHeader({required this.student});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _ProfileCurveClipper(),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF7C3AED),
              Color(0xFF5B21B6),
              Color(0xFF3B0A8C),
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 40),
            child: Column(
              children: [
                const SizedBox(height: 8),
                // Avatar with ring
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.5),
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      gradient: student.photoBase64.isEmpty
                          ? const LinearGradient(
                              colors: [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      image: student.photoBase64.isNotEmpty
                          ? DecorationImage(
                              image: MemoryImage(
                                  base64Decode(student.photoBase64)),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: student.photoBase64.isEmpty
                        ? Center(
                            child: Text(
                              student.initials.toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFF5B21B6),
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  student.fullName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  student.email,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(student.levelIcon,
                          style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      const Text(
                        'Level',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: 1,
                        height: 14,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                      Text(
                        '${student.level}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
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

class _ProfileCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 36);
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height + 12,
      size.width,
      size.height - 36,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ---------------------------------------------------------------------------
//  QUICK ACTION BUTTON
// ---------------------------------------------------------------------------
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
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: AppTextStyles.subheading.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  STATS GRID
// ---------------------------------------------------------------------------
class _StatsGrid extends StatelessWidget {
  final Student student;
  const _StatsGrid({required this.student});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Your Stats'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.quiz_rounded,
                label: 'Quizzes',
                value: '${student.quizzesTaken}',
                gradient: const [Color(0xFF7C3AED), Color(0xFFA855F7)],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.check_circle_rounded,
                label: 'Accuracy',
                value: student.accuracy,
                gradient: const [Color(0xFF10B981), Color(0xFF34D399)],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.stars_rounded,
                label: 'Total XP',
                value: '${student.totalPoints}',
                gradient: const [Color(0xFFF59E0B), Color(0xFFFBBF24)],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                icon: Icons.timer_rounded,
                label: 'Avg Time',
                value: student.averageTime,
                gradient: const [Color(0xFF3B82F6), Color(0xFF60A5FA)],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.purple600,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(title, style: AppTextStyles.label),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final List<Color> gradient;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTextStyles.h2.copyWith(
              fontSize: 22,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  XP PROGRESS CARD
// ---------------------------------------------------------------------------
class _XpCard extends StatelessWidget {
  final Student student;
  const _XpCard({required this.student});

  static const List<int> _levels = [0, 200, 600, 1500, 4000];
  static const List<String> _names = [
    'Beginner', 'Explorer', 'Scholar', 'Expert', 'Master'
  ];

  double get _progress {
    if (student.level >= 5) return 1.0;
    final min = _levels[student.level - 1];
    final max = _levels[student.level];
    final range = (max - min).clamp(1, double.infinity);
    return ((student.totalPoints - min) / range).clamp(0.0, 1.0);
  }

  int get _nextXp =>
      student.level >= 5 ? student.totalPoints : _levels[student.level];

  @override
  Widget build(BuildContext context) {
    final isMax = student.level >= 5;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDDD6FE)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Level ${student.level}',
                        style: AppTextStyles.subheading.copyWith(
                          color: const Color(0xFF5B21B6),
                        ),
                      ),
                      Text(
                        _names[(student.level - 1).clamp(0, 4)],
                        style: AppTextStyles.caption.copyWith(
                          color: const Color(0xFF7C3AED),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isMax
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isMax ? 'MAX' : 'Next: ${_names[student.level]}',
                  style: AppTextStyles.captionBold.copyWith(
                    color: isMax
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFD97706),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(
                  height: 10,
                  color: const Color(0xFFDDD6FE),
                ),
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  widthFactor: _progress,
                  child: Container(
                    height: 10,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${student.totalPoints} XP',
                style: AppTextStyles.subheading.copyWith(
                  color: const Color(0xFF5B21B6),
                  fontSize: 14,
                ),
              ),
              Text(
                isMax
                    ? 'Max level!'
                    : '${_nextXp - student.totalPoints} XP to next level',
                style: AppTextStyles.caption.copyWith(
                  color: const Color(0xFF7C3AED),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  ACHIEVEMENTS
// ---------------------------------------------------------------------------
class _AchievementsSection extends StatelessWidget {
  final Student student;
  const _AchievementsSection({required this.student});

  @override
  Widget build(BuildContext context) {
    final unlocked = <_Achievement>[
      _Achievement(
        icon: Icons.rocket_launch_rounded,
        title: 'First Quiz',
        color: const Color(0xFF7C3AED),
        unlocked: student.quizzesTaken >= 1,
      ),
      _Achievement(
        icon: Icons.local_fire_department_rounded,
        title: 'On Fire',
        color: const Color(0xFFEF4444),
        unlocked: student.quizzesTaken >= 5,
      ),
      _Achievement(
        icon: Icons.emoji_events_rounded,
        title: 'Top Scorer',
        color: const Color(0xFFD97706),
        unlocked: double.tryParse(student.accuracy.replaceAll('%', '')) !=
                null &&
            double.parse(student.accuracy.replaceAll('%', '')) >= 80,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Achievements'),
        const SizedBox(height: 12),
        Row(
          children: List.generate(unlocked.length, (i) {
            final a = unlocked[i];
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: i == 0 ? 0 : 5,
                  right: i == unlocked.length - 1 ? 0 : 5,
                ),
                child: _AchievementTile(achievement: a),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.purple600,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(title, style: AppTextStyles.label),
      ],
    );
  }
}

class _Achievement {
  final IconData icon;
  final String title;
  final Color color;
  final bool unlocked;

  const _Achievement({
    required this.icon,
    required this.title,
    required this.color,
    required this.unlocked,
  });
}

class _AchievementTile extends StatelessWidget {
  final _Achievement achievement;
  const _AchievementTile({required this.achievement});

  @override
  Widget build(BuildContext context) {
    final unlocked = achievement.unlocked;
    return AnimatedContainer(
      duration: AppSpacing.durNormal,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      decoration: BoxDecoration(
        color: unlocked
            ? achievement.color.withValues(alpha: 0.08)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked
              ? achievement.color.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: unlocked
                  ? LinearGradient(
                      colors: [
                        achievement.color,
                        achievement.color.withValues(alpha: 0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: unlocked ? null : AppColors.surfaceAlt,
              boxShadow: unlocked
                  ? [
                      BoxShadow(
                        color: achievement.color.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              unlocked ? achievement.icon : Icons.lock_rounded,
              color: unlocked ? Colors.white : AppColors.textMuted,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            unlocked ? 'Unlocked!' : achievement.title,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: unlocked ? achievement.color : AppColors.textMuted,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          if (unlocked)
            Text(
              achievement.title,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  LEVEL ROADMAP
// ---------------------------------------------------------------------------
class _LevelRoadmap extends StatelessWidget {
  final int currentLevel;
  const _LevelRoadmap({required this.currentLevel});

  @override
  Widget build(BuildContext context) {
    final levels = const [
      (1, 'Beginner', '0 XP'),
      (2, 'Explorer', '200 XP'),
      (3, 'Scholar', '600 XP'),
      (4, 'Expert', '1,500 XP'),
      (5, 'Master', '4,000 XP'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Level Roadmap'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: List.generate(levels.length, (i) {
              final reached = currentLevel > i;
              final isCurrent = currentLevel == i + 1;
              return Expanded(
                child: Column(
                  children: [
                    // Connecting line
                    if (i > 0)
                      Positioned(
                        child: Container(
                          height: 2,
                          color:
                              reached ? AppColors.purple600 : AppColors.border,
                        ),
                      ),
                    // Circle
                    Container(
                      width: isCurrent ? 42 : 36,
                      height: isCurrent ? 42 : 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: reached || isCurrent
                            ? const LinearGradient(
                                colors: [
                                  Color(0xFF7C3AED),
                                  Color(0xFFA855F7),
                                ],
                              )
                            : null,
                        color: !reached && !isCurrent
                            ? AppColors.surfaceAlt
                            : null,
                        border: Border.all(
                          color: reached || isCurrent
                              ? const Color(0xFF7C3AED)
                              : AppColors.border,
                          width: isCurrent ? 2.5 : 1.5,
                        ),
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF7C3AED)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '${levels[i].$1}',
                          style: TextStyle(
                            color: reached || isCurrent
                                ? Colors.white
                                : AppColors.textMuted,
                            fontWeight: FontWeight.w800,
                            fontSize: isCurrent ? 16 : 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      levels[i].$2,
                      style: AppTextStyles.caption.copyWith(
                        color: reached || isCurrent
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontWeight:
                            isCurrent ? FontWeight.w700 : FontWeight.w600,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      levels[i].$3,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.purple600,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(title, style: AppTextStyles.label),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
//  NOVA ENCOURAGEMENT
// ---------------------------------------------------------------------------
class _NovaEncouragement extends StatelessWidget {
  final Student student;
  const _NovaEncouragement({required this.student});

  String get _message {
    if (student.quizzesTaken == 0) {
      return "Ready to begin your journey? I'll be with you every step!";
    }
    final acc =
        double.tryParse(student.accuracy.replaceAll('%', '')) ?? 0;
    if (acc >= 80) return "You're crushing it! Keep that momentum going!";
    if (acc >= 60) return "Solid work! A little practice and you'll be a pro.";
    return "Every expert started as a beginner \u2014 let's keep learning!";
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDDD6FE)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _message,
              style: AppTextStyles.bodyBold.copyWith(
                color: const Color(0xFF5B21B6),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
