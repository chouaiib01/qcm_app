import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import 'welcome_screen.dart';
import 'progress_screen.dart';

class SettingsScreen extends StatefulWidget {
  final Student? student;
  final bool isGuest;

  const SettingsScreen({
    super.key,
    required this.student,
    required this.isGuest,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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
          if (widget.student != null) ...[
            _AccountCard(student: widget.student!),
            const SizedBox(height: AppSpacing.xl),
          ],
          if (!widget.isGuest)
            const _SectionLabel(label: 'PROGRESS'),
          if (!widget.isGuest)
            _SettingsTile(
              icon: Icons.bar_chart_rounded,
              iconColor: AppColors.success,
              title: 'My Progress',
              subtitle: 'Subject-level stats & history',
              onTap: () {
                if (widget.student == null) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProgressScreen(
                      student: widget.student!,
                      subjects: const [],
                    ),
                  ),
                );
              },
            ),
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
                  const Text(
                    'Learn, play, and grow with Professor Nova.',
                  ),
                ],
              );
            },
          ),
          _SettingsTile(
            icon: Icons.shield_outlined,
            iconColor: AppColors.info,
            title: 'Privacy policy',
            onTap: () {},
          ),
          _SettingsTile(
            icon: Icons.description_outlined,
            iconColor: AppColors.info,
            title: 'Terms of service',
            onTap: () {},
          ),
          const SizedBox(height: AppSpacing.xxxl),
          AppSecondaryButton(
            label: 'Logout',
            icon: Icons.logout_rounded,
            color: AppColors.error,
            onPressed: widget.isGuest ? null : _logout,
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
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      gradient: AppColors.headerGradient,
      border: Border.all(color: AppColors.purple200),
      elevation: 1,
      radius: AppSpacing.radiusXl,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Colors.white, AppColors.purple100],
              ),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Center(
              child: Text(
                student.initials.toUpperCase(),
                style: AppTextStyles.subheading.copyWith(
                  color: AppColors.purple800,
                  fontSize: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  student.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.subheading.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  student.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 8),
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
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Text(label, style: AppTextStyles.label),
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
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      elevation: 1,
      onTap: onTap,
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
          const SizedBox(width: AppSpacing.md),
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
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      elevation: 1,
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
          const SizedBox(width: AppSpacing.md),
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
    );
  }
}