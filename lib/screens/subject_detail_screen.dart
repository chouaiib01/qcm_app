import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/subject.dart';
import '../widgets/staggered_entry.dart';

class SubjectDetailScreen extends StatefulWidget {
  static const String randomAllKey = '__random_all__';

  /// Display names for raw Firebase chapter / collection names.
  static const Map<String, String> chapterDisplayNames = {
    'homme': 'Homme',
    'femme': 'Femme',
    'procreation': 'Procréation',
    'genetique_brassage': 'Brassage',
    'genetique_formelle': 'Diploïdie',
    'genetique_humaine': 'Génétique Humaine',
    'evolution': 'Évolution',
    'tissu_nerveux': 'Tissu Nerveux',
    'neuro': 'Neuro',
    'muscle': 'Muscle',
    'soi_et_non_soi': 'Soi & Non-Soi',
    'déroulement': 'Déroulement',
    'dysfonctionnement': 'Dysfonctionnement',
  };

  final Subject subject;
  final List<String> chapters;
  final Map<String, List<int>>? chapterProgress;
  final Map<String, Map<String, dynamic>>? persistedChapterProgress;

  /// Total question count for the entire subject (includes everything in
  /// the subject — used in the header so the user sees the real total).
  final int totalQuestionCount;

  const SubjectDetailScreen({
    super.key,
    required this.subject,
    required this.chapters,
    required this.totalQuestionCount,
    this.chapterProgress,
    this.persistedChapterProgress,
  });

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

/// Visual specification for a chapter card. Each chapter gets its own
/// icon, two-stop gradient, and group label for sectioning.
class _ChapterSpec {
  final String key;
  final IconData icon;
  final List<Color> gradient;
  final String group;
  final String tagline;

  const _ChapterSpec({
    required this.key,
    required this.icon,
    required this.gradient,
    required this.group,
    required this.tagline,
  });
}

/// Canonical chapter order plus per-chapter visual data.
const List<_ChapterSpec> _chapterSpecs = [
  _ChapterSpec(
    key: 'homme',
    icon: Icons.male_rounded,
    gradient: [Color(0xFF06B6D4), Color(0xFF0891B2)],
    group: 'Anatomie & Reproduction',
    tagline: 'Système reproducteur masculin',
  ),
  _ChapterSpec(
    key: 'femme',
    icon: Icons.female_rounded,
    gradient: [Color(0xFFEC4899), Color(0xFFBE185D)],
    group: 'Anatomie & Reproduction',
    tagline: 'Système reproducteur féminin',
  ),
  _ChapterSpec(
    key: 'procreation',
    icon: Icons.favorite_rounded,
    gradient: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
    group: 'Anatomie & Reproduction',
    tagline: 'De la fécondation à la naissance',
  ),
  _ChapterSpec(
    key: 'genetique_brassage',
    icon: Icons.scatter_plot_rounded,
    gradient: [Color(0xFF0EA5E9), Color(0xFF0369A1)],
    group: 'Génétique',
    tagline: 'Brassage génétique et diversité',
  ),
  _ChapterSpec(
    key: 'genetique_formelle',
    icon: Icons.account_tree_rounded,
    gradient: [Color(0xFF10B981), Color(0xFF047857)],
    group: 'Génétique',
    tagline: 'Lois de Mendel et diploïdie',
  ),
  _ChapterSpec(
    key: 'genetique_humaine',
    icon: Icons.psychology_rounded,
    gradient: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
    group: 'Génétique',
    tagline: 'Génétique humaine et hérédité',
  ),
  _ChapterSpec(
    key: 'evolution',
    icon: Icons.timeline_rounded,
    gradient: [Color(0xFFF59E0B), Color(0xFFB45309)],
    group: 'Évolution',
    tagline: 'Théories de l\'évolution',
  ),
  _ChapterSpec(
    key: 'tissu_nerveux',
    icon: Icons.sensors_rounded,
    gradient: [Color(0xFFDC2626), Color(0xFF991B1B)],
    group: 'Système Nerveux',
    tagline: 'Structure du tissu nerveux',
  ),
  _ChapterSpec(
    key: 'neuro',
    icon: Icons.bolt_rounded,
    gradient: [Color(0xFFEF4444), Color(0xFFB91C1C)],
    group: 'Système Nerveux',
    tagline: 'Influx nerveux et synapses',
  ),
  _ChapterSpec(
    key: 'muscle',
    icon: Icons.fitness_center_rounded,
    gradient: [Color(0xFFF97316), Color(0xFFC2410C)],
    group: 'Système Nerveux',
    tagline: 'Contraction musculaire',
  ),
  _ChapterSpec(
    key: 'soi_et_non_soi',
    icon: Icons.shield_rounded,
    gradient: [Color(0xFF22C55E), Color(0xFF15803D)],
    group: 'Imuunité',
    tagline: 'Système immunitaire',
  ),
  _ChapterSpec(
    key: 'déroulement',
    icon: Icons.cyclone_rounded,
    gradient: [Color(0xFF14B8A6), Color(0xFF0F766E)],
    group: 'Imuunité',
    tagline: 'Déroulement normal',
  ),
  _ChapterSpec(
    key: 'dysfonctionnement',
    icon: Icons.warning_rounded,
    gradient: [Color(0xFFE11D48), Color(0xFF9F1239)],
    group: 'Imuunité',
    tagline: 'Pathologies et dérèglements',
  ),
];

_ChapterSpec? _specFor(String key) {
  for (final s in _chapterSpecs) {
    if (s.key == key) return s;
  }
  return null;
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final subject = widget.subject;
    final chapters = widget.chapters;
    final progress = widget.chapterProgress;

    // Compute totals for the header stats strip.
    // The header uses the subject's REAL total (passed in), not the Random
    // card's pool — the two numbers can differ when Random draws from a
    // subset of the subject's questions.
    final randomProgress = progress?[SubjectDetailScreen.randomAllKey];
    final totalQuestions = widget.totalQuestionCount;
    final completedQuestions = randomProgress?.first ?? 0;

    // Group chapters by section in canonical order.
    final groups = <String, List<_ChapterSpec>>{};
    for (final ch in chapters) {
      final spec = _specFor(ch);
      if (spec != null) {
        groups.putIfAbsent(spec.group, () => []).add(spec);
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ───── App bar with hero header ─────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: subject.color,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: _HeroHeader(
                subject: subject,
                chapterCount: chapters.length,
                totalQuestions: totalQuestions,
                completedQuestions: completedQuestions,
              ),
            ),
          ),

          // ───── Content ─────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate.fixed([
                // Random hero card
                StaggeredEntry(
                  delayMs: 60,
                  child: _RandomAllCard(
                    accentColor: subject.color,
                    progress: randomProgress,
                    onTap: () =>
                        Navigator.of(context).pop(SubjectDetailScreen.randomAllKey),
                  ),
                ),

                const SizedBox(height: 28),

                // Section: Chapters header
                if (chapters.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 22,
                          decoration: BoxDecoration(
                            color: subject.color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'CHAPITRES',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${chapters.length} au total',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Render chapters grouped by section.
                if (chapters.isNotEmpty)
                  ..._buildGroupedChapters(context, groups, progress)
                else
                  _EmptyState(subject: subject),

                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroupedChapters(
    BuildContext context,
    Map<String, List<_ChapterSpec>> groups,
    Map<String, List<int>>? progress,
  ) {
    final widgets = <Widget>[];
    var chapterIndex = 0;
    final totalChapters = widget.chapters.length;

    groups.forEach((groupName, specs) {
      widgets.add(
        StaggeredEntry(
          delayMs: 140 + chapterIndex * 35,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 6),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.purple50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.purple200),
                  ),
                  child: Text(
                    groupName.toUpperCase(),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.purple700,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.purple200,
                          AppColors.purple200.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      for (final spec in specs) {
        final delay = 180 + chapterIndex * 50;
        widgets.add(
          StaggeredEntry(
            delayMs: delay,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: chapterIndex < totalChapters - 1 ? 12 : 0,
              ),
              child: _ChapterCard(
                spec: spec,
                progress: progress?[spec.key],
                persistedProgress: widget
                    .persistedChapterProgress?['${widget.subject.id}|${spec.key}'],
                onTap: () => Navigator.of(context).pop(spec.key),
              ),
            ),
          ),
        );
        chapterIndex++;
      }
    });

    return widgets;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  HERO HEADER
// ─────────────────────────────────────────────────────────────────────────────
class _HeroHeader extends StatelessWidget {
  final Subject subject;
  final int chapterCount;
  final int totalQuestions;
  final int completedQuestions;

  const _HeroHeader({
    required this.subject,
    required this.chapterCount,
    required this.totalQuestions,
    required this.completedQuestions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            subject.color,
            Color.lerp(subject.color, Colors.black, 0.25) ?? subject.color,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            top: -30,
            right: -30,
            child: _Circle(diameter: 140, opacity: 0.15),
          ),
          Positioned(
            bottom: -50,
            left: -40,
            child: _Circle(diameter: 180, opacity: 0.10),
          ),
          // Content
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Emoji badge
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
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
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          subject.name,
                          style: AppTextStyles.h1.copyWith(
                            color: Colors.white,
                            fontSize: 22,
                            height: 1.1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        _HeaderStats(
                          chapterCount: chapterCount,
                          totalQuestions: totalQuestions,
                          completedQuestions: completedQuestions,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final double diameter;
  final double opacity;
  const _Circle({required this.diameter, required this.opacity});
  @override
  Widget build(BuildContext context) => Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: opacity),
        ),
      );
}

class _HeaderStats extends StatelessWidget {
  final int chapterCount;
  final int totalQuestions;
  final int completedQuestions;

  const _HeaderStats({
    required this.chapterCount,
    required this.totalQuestions,
    required this.completedQuestions,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatPill(icon: Icons.menu_book_rounded, label: '$chapterCount chapitres'),
        const SizedBox(width: 8),
        _StatPill(icon: Icons.quiz_rounded, label: '$totalQuestions questions'),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatPill({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 13),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  RANDOM ALL HERO CARD
// ─────────────────────────────────────────────────────────────────────────────
class _RandomAllCard extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;

  const _RandomAllCard({
    required this.accentColor,
    required this.onTap,
    this.progress,
  });

  @override
  State<_RandomAllCard> createState() => _RandomAllCardState();
}

class _RandomAllCardState extends State<_RandomAllCard>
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
    final progress = widget.progress;
    final hasProgress = progress != null && progress.last > 0;
    final percent =
        hasProgress ? ((progress.first / progress.last) * 100).round() : 0;

    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.035);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(28),
          splashColor: Colors.white.withValues(alpha: 0.15),
          child: Stack(
            children: [
              // Background gradient
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF7C3AED),
                      const Color(0xFF5B21B6),
                      const Color(0xFF3B0764),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -20,
                      right: -20,
                      child: _Circle(diameter: 120, opacity: 0.10),
                    ),
                    Positioned(
                      bottom: -40,
                      left: -30,
                      child: _Circle(diameter: 160, opacity: 0.06),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(22),
                      child: Row(
                        children: [
                          // Shuffle badge with shimmer ring
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.30),
                                  Colors.white.withValues(alpha: 0.10),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.shuffle_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Random',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  // Show only the count IN this card —
                                  // never the whole-subject total.
                                  hasProgress
                                      ? '${progress.first} / ${progress.last} résolus · $percent%'
                                      : 'Aucune question disponible dans Random',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (hasProgress) ...[
                                  const SizedBox(height: 12),
                                  _ProgressBar(
                                    fraction: progress.first / progress.last,
                                    color: Colors.white,
                                    bgOpacity: 0.22,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.20),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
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
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CHAPTER CARD
// ─────────────────────────────────────────────────────────────────────────────
class _ChapterCard extends StatefulWidget {
  final _ChapterSpec spec;
  final VoidCallback onTap;
  final List<int>? progress;
  final Map<String, dynamic>? persistedProgress;

  const _ChapterCard({
    required this.spec,
    required this.onTap,
    this.progress,
    this.persistedProgress,
  });

  @override
  State<_ChapterCard> createState() => _ChapterCardState();
}

class _ChapterCardState extends State<_ChapterCard>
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
    final spec = widget.spec;
    final progress = widget.progress;
    final hasProgress = progress != null && progress.last > 0;
    final percent =
        hasProgress ? ((progress.first / progress.last) * 100).round() : 0;
    final displayName =
        SubjectDetailScreen.chapterDisplayNames[spec.key] ?? spec.key;
    final correctCount = widget.persistedProgress?['correctAnswers'] ?? 0;
    final wrongCount = widget.persistedProgress?['wrongAnswers'] ?? 0;

    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.03);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(22),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border, width: 1),
              boxShadow: AppColors.shadowSm,
            ),
            child: Stack(
              children: [
                // Left gradient strip — accent color
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: spec.gradient,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(22),
                        bottomLeft: Radius.circular(22),
                      ),
                    ),
                  ),
                ),
                // Subtle gradient background on the icon area
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 110,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          spec.gradient.first.withValues(alpha: 0.08),
                          spec.gradient.first.withValues(alpha: 0.0),
                        ],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(22),
                        bottomLeft: Radius.circular(22),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.fromLTRB(18, 16, 16, 16),
                  child: Row(
                    children: [
                      // Circular progress ring with icon inside
                      _CircularIcon(
                        gradient: spec.gradient,
                        icon: spec.icon,
                        fraction:
                            hasProgress ? progress.first / progress.last : 0.0,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    displayName,
                                    style: AppTextStyles.subheading.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (hasProgress) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: percent == 100
                                          ? const Color(0xFF10B981)
                                              .withValues(alpha: 0.15)
                                          : spec.gradient.first
                                              .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$percent%',
                                      style: TextStyle(
                                        color: percent == 100
                                            ? const Color(0xFF047857)
                                            : spec.gradient.last,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              hasProgress
                                  ? '${progress.first} / ${progress.last} questions'
                                  : spec.tagline,
                              style: AppTextStyles.caption.copyWith(
                                color: hasProgress
                                    ? AppColors.textSecondary
                                    : AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (correctCount > 0 || wrongCount > 0) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _MiniStat(
                                    icon: Icons.check_circle_rounded,
                                    color: const Color(0xFF10B981),
                                    value: correctCount,
                                  ),
                                  const SizedBox(width: 10),
                                  _MiniStat(
                                    icon: Icons.cancel_rounded,
                                    color: const Color(0xFFEF4444),
                                    value: wrongCount,
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: spec.gradient.first,
                          size: 16,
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

class _CircularIcon extends StatelessWidget {
  final List<Color> gradient;
  final IconData icon;
  final double fraction;

  const _CircularIcon({
    required this.gradient,
    required this.icon,
    required this.fraction,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background ring
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: gradient.first.withValues(alpha: 0.18),
                width: 4,
              ),
            ),
          ),
          // Progress ring
          SizedBox(
            width: 64,
            height: 64,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return CircularProgressIndicator(
                  value: value,
                  strokeWidth: 4,
                  backgroundColor: Colors.transparent,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(gradient.first),
                );
              },
            ),
          ),
          // Icon badge in center
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradient,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: gradient.first.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int value;
  const _MiniStat(
      {required this.icon, required this.color, required this.value});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 12),
        const SizedBox(width: 3),
        Text(
          '$value',
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  PROGRESS BAR (used by Random card)
// ─────────────────────────────────────────────────────────────────────────────
class _ProgressBar extends StatelessWidget {
  final double fraction;
  final Color color;
  final double bgOpacity;

  const _ProgressBar({
    required this.fraction,
    required this.color,
    this.bgOpacity = 0.2,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: color.withValues(alpha: bgOpacity),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  EMPTY STATE
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final Subject subject;
  const _EmptyState({required this.subject});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: subject.color.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  subject.color.withValues(alpha: 0.20),
                  subject.color.withValues(alpha: 0.05),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: subject.color,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun chapitre trouvé',
            style: AppTextStyles.h3,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Utilise Random pour pratiquer toutes les questions.',
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
