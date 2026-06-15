import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../models/student.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'login_screen.dart';

class SubscriptionScreen extends StatefulWidget {
  final Student? student;
  final bool isGuest;

  const SubscriptionScreen({
    super.key,
    this.student,
    required this.isGuest,
  });

  @override
  State<SubscriptionScreen> createState() =>
      _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _isLoading = false;

  Future<void> _selectPlan(String plan) async {
    if (widget.isGuest) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    if (plan == 'free') {
      setState(() => _isLoading = true);
      final userId = AuthService().currentUser?.uid;
      if (userId != null) {
        await FirestoreService().updatePlan(
            userId: userId, plan: plan);
      }
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.pop(context);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _PaymentDialog(plan: plan),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      final userId = AuthService().currentUser?.uid;
      if (userId != null) {
        await FirestoreService().updatePlan(
            userId: userId, plan: plan);
      }
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.correct,
          content: Text(
            '🎉 ${_planName(plan)} plan activated!',
            style: const TextStyle(
                color: AppTheme.background,
                fontWeight: FontWeight.w700),
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  String _planName(String plan) {
    switch (plan) {
      case 'basic':    return 'Basic';
      case 'advanced': return 'Advanced';
      case 'premium':  return 'Premium';
      default:         return 'Free';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPlan = widget.student?.plan ?? 'free';

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // ── Top bar ──────────────────────────────
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios,
                        color: AppTheme.textMuted, size: 18),
                    padding: EdgeInsets.zero,
                  ),
                  Text('Subscription Plans',
                      style: AppTheme.subheading),
                ],
              ),
              const SizedBox(height: 20),

              // ── Header ───────────────────────────────
              const Text('🚀',
                  style: TextStyle(fontSize: 44)),
              const SizedBox(height: 12),
              Text('Choose Your Plan',
                  style: AppTheme.heading),
              const SizedBox(height: 8),
              Text('Unlock more subjects & features',
                  style: AppTheme.body,
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),

              // Guest banner
              if (widget.isGuest)
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppTheme.correct.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppTheme.correct.withOpacity(0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppTheme.correct, size: 16),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Login or create an account to subscribe',
                          style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Free Plan ─────────────────────────────
              _PlanCard(
                icon:      '🆓',
                name:      'Free',
                price:     '0 DT',
                period:    'forever',
                color:     AppTheme.textMuted,
                isCurrent: currentPlan == 'free',
                isPopular: false,
                features: const [
                  _Feature('Access to Free subjects', true),
                  _Feature('Online access only',      true),
                  _Feature('5 hearts per session',    true),
                  _Feature('Ads to refill hearts',    true),
                  _Feature('No points or stats',      false),
                  _Feature('Offline access',          false),
                ],
                onSelect: _isLoading ? null : () => _selectPlan('free'),
                isGuest: widget.isGuest,
              ),
              const SizedBox(height: 14),

              // ── Basic Plan ────────────────────────────
              _PlanCard(
                icon:      '⭐',
                name:      'Basic',
                price:     '9.99 DT',
                period:    'per month',
                color:     AppTheme.correct,
                isCurrent: currentPlan == 'basic',
                isPopular: false,
                features: const [
                  _Feature('Access to Free subjects', true),
                  _Feature('Points & levels',         true),
                  _Feature('Full stats & progress',   true),
                  _Feature('Leaderboard access',      true),
                  _Feature('Offline access',          true),
                  _Feature('No ads or hearts',        true),
                ],
                onSelect:
                    _isLoading ? null : () => _selectPlan('basic'),
                isGuest: widget.isGuest,
              ),
              const SizedBox(height: 14),

              // ── Advanced Plan ─────────────────────────
              _PlanCard(
                icon:      '🎓',
                name:      'Advanced',
                price:     '14.99 DT',
                period:    'per month',
                color:     AppTheme.bioColor,
                isCurrent: currentPlan == 'advanced',
                isPopular: false,
                features: const [
                  _Feature('Access to Advanced subjects', true),
                  _Feature('Points & levels',             true),
                  _Feature('Full stats & progress',       true),
                  _Feature('Leaderboard access',          true),
                  _Feature('Offline access',              true),
                  _Feature('No ads or hearts',            true),
                ],
                onSelect: _isLoading
                    ? null
                    : () => _selectPlan('advanced'),
                isGuest: widget.isGuest,
              ),
              const SizedBox(height: 14),

              // ── Premium Plan ──────────────────────────
              _PlanCard(
                icon:      '👑',
                name:      'Premium',
                price:     '24.99 DT',
                period:    'per month',
                color:     AppTheme.points,
                isCurrent: currentPlan == 'premium',
                isPopular: true,
                features: const [
                  _Feature('ALL subjects unlocked',   true),
                  _Feature('Points & levels',         true),
                  _Feature('Full stats & progress',   true),
                  _Feature('Leaderboard access',      true),
                  _Feature('Offline access',          true),
                  _Feature('No ads or hearts',        true),
                ],
                onSelect: _isLoading
                    ? null
                    : () => _selectPlan('premium'),
                isGuest: widget.isGuest,
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Feature ───────────────────────────────────────
class _Feature {
  final String text;
  final bool included;
  const _Feature(this.text, this.included);
}

// ── Plan Card ─────────────────────────────────────
class _PlanCard extends StatelessWidget {
  final String icon;
  final String name;
  final String price;
  final String period;
  final Color color;
  final bool isCurrent;
  final bool isPopular;
  final List<_Feature> features;
  final VoidCallback? onSelect;
  final bool isGuest;

  const _PlanCard({
    required this.icon,
    required this.name,
    required this.price,
    required this.period,
    required this.color,
    required this.isCurrent,
    required this.isPopular,
    required this.features,
    required this.onSelect,
    required this.isGuest,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrent ? color : AppTheme.cardBorder,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: const BorderRadius.only(
                topLeft:  Radius.circular(15),
                topRight: Radius.circular(15),
              ),
            ),
            child: Row(
              children: [
                Text(icon,
                    style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(name,
                              style: TextStyle(
                                color: color,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              )),
                          if (isPopular) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius:
                                    BorderRadius.circular(99),
                              ),
                              child: const Text('POPULAR',
                                  style: TextStyle(
                                    color: AppTheme.background,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  )),
                            ),
                          ],
                          if (isCurrent) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.2),
                                borderRadius:
                                    BorderRadius.circular(99),
                                border:
                                    Border.all(color: color),
                              ),
                              child: Text('CURRENT',
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  )),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: price,
                              style: TextStyle(
                                color: color,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: '  $period',
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12,
                              ),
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

          // Features
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ...features.map((f) => Padding(
                      padding:
                          const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Icon(
                            f.included
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: f.included
                                ? AppTheme.correct
                                : AppTheme.cardBorder,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Text(f.text,
                              style: TextStyle(
                                color: f.included
                                    ? AppTheme.textPrimary
                                    : AppTheme.textMuted,
                                fontSize: 13,
                              )),
                        ],
                      ),
                    )),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isCurrent ? null : onSelect,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isCurrent ? AppTheme.cardBorder : color,
                      foregroundColor: isCurrent
                          ? AppTheme.textMuted
                          : AppTheme.background,
                      padding: const EdgeInsets.symmetric(
                          vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(11)),
                    ),
                    child: Text(
                      isCurrent
                          ? 'Current Plan'
                          : isGuest
                              ? 'Login to Subscribe'
                              : 'Get $name',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14),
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

// ── Payment Dialog ────────────────────────────────
class _PaymentDialog extends StatelessWidget {
  final String plan;
  const _PaymentDialog({required this.plan});

  String get _price {
    switch (plan) {
      case 'basic':    return '9.99 DT';
      case 'advanced': return '14.99 DT';
      case 'premium':  return '24.99 DT';
      default:         return '0 DT';
    }
  }

  String get _name {
    switch (plan) {
      case 'basic':    return 'Basic';
      case 'advanced': return 'Advanced';
      case 'premium':  return 'Premium';
      default:         return 'Free';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💳',
                style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            Text('Confirm Purchase',
                style: AppTheme.subheading),
            const SizedBox(height: 8),
            Text(
              '$_name Plan — $_price/month',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.correct.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppTheme.correct.withOpacity(0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline,
                      color: AppTheme.correct, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Demo app — no real payment processed.',
                      style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textMuted,
                      side: const BorderSide(
                          color: AppTheme.cardBorder),
                      padding: const EdgeInsets.symmetric(
                          vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(10)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.correct,
                      foregroundColor: AppTheme.background,
                      padding: const EdgeInsets.symmetric(
                          vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(10)),
                    ),
                    child: const Text('Confirm',
                        style: TextStyle(
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}