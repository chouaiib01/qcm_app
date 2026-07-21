import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/subject.dart';
import '../widgets/staggered_entry.dart';

class SubjectDetailScreen extends StatefulWidget {
  static const String randomAllKey = '__random_all__';
  static const String hommeKey = '__homme__';
  static const String femmeKey = '__femme__';
  static const String procreationKey = '__procreation__';
  static const String brassageKey = '__brassage__';
  static const String diploidieKey = '__diploidie__';

  /// Display names for raw Firebase chapter names
  static const Map<String, String> chapterDisplayNames = {
    'genetique_brassage': 'Brassage',
    'genetique_formelle': 'Diploidie',
  };

  final Subject subject;
  final List<String> chapters;
  final Map<String, List<int>>? chapterProgress;
  final Map<String, Map<String, dynamic>>? persistedChapterProgress;

  const SubjectDetailScreen({
    super.key,
    required this.subject,
    required this.chapters,
    this.chapterProgress,
    this.persistedChapterProgress,
  });

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final subject = widget.subject;
    final chapters = widget.chapters;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(subject.name, style: AppTextStyles.h2),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            children: [
              StaggeredEntry(
                delayMs: 50,
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            subject.color.withValues(alpha: 0.3),
                            subject.color.withValues(alpha: 0.08),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: subject.color.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: subject.color.withValues(alpha: 0.18),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(subject.emoji, style: const TextStyle(fontSize: 38)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Choose your practice',
                      style: AppTextStyles.h2.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pick a chapter or go random with all questions',
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              StaggeredEntry(
                delayMs: 120,
                child: _RandomAllCard(
                  accentColor: subject.color,
                  progress: widget.chapterProgress?[SubjectDetailScreen.randomAllKey],
                  onTap: () => Navigator.of(context).pop(SubjectDetailScreen.randomAllKey),
                ),
              ),

              const SizedBox(height: 12),

              StaggeredEntry(
                delayMs: 150,
                child: _HommeCard(
                  accentColor: subject.color,
                  progress: widget.chapterProgress?[SubjectDetailScreen.hommeKey],
                  onTap: () => Navigator.of(context).pop(SubjectDetailScreen.hommeKey),
                ),
              ),

              const SizedBox(height: 12),

              StaggeredEntry(
                delayMs: 170,
                child: _FemmeCard(
                  accentColor: subject.color,
                  progress: widget.chapterProgress?[SubjectDetailScreen.femmeKey],
                  onTap: () => Navigator.of(context).pop(SubjectDetailScreen.femmeKey),
                ),
              ),

              const SizedBox(height: 12),

              StaggeredEntry(
                delayMs: 190,
                child: _ProcreationCard(
                  accentColor: subject.color,
                  progress: widget.chapterProgress?[SubjectDetailScreen.procreationKey],
                  onTap: () => Navigator.of(context).pop(SubjectDetailScreen.procreationKey),
                ),
              ),

              const SizedBox(height: 12),

              StaggeredEntry(
                delayMs: 210,
                child: _BrassageCard(
                  accentColor: subject.color,
                  progress: widget.chapterProgress?[SubjectDetailScreen.brassageKey],
                  onTap: () => Navigator.of(context).pop(SubjectDetailScreen.brassageKey),
                ),
              ),

              const SizedBox(height: 12),

              StaggeredEntry(
                delayMs: 230,
                child: _DiploidieCard(
                  accentColor: subject.color,
                  progress: widget.chapterProgress?[SubjectDetailScreen.diploidieKey],
                  onTap: () => Navigator.of(context).pop(SubjectDetailScreen.diploidieKey),
                ),
              ),

              const SizedBox(height: 20),

              if (chapters.isNotEmpty)
                ...List.generate(chapters.length, (i) {
                  return StaggeredEntry(
                    delayMs: 180 + (i * 60),
                    child: Padding(
                      padding: EdgeInsets.only(bottom: i < chapters.length - 1 ? 10 : 0),
                      child: _ChapterCard(
                        chapter: chapters[i],
                        accentColor: subject.color,
                        progress: widget.chapterProgress?[chapters[i]],
                        persistedProgress: widget.persistedChapterProgress?['${subject.id}|${chapters[i]}'],
                        onTap: () => Navigator.of(context).pop(chapters[i]),
                      ),
                    ),
                  );
                }),

              if (chapters.isEmpty)
                StaggeredEntry(
                  delayMs: 180,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'No chapters found — use Random All to practice all questions',
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RandomAllCard extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;

  const _RandomAllCard({required this.accentColor, required this.onTap, this.progress});

  @override
  State<_RandomAllCard> createState() => _RandomAllCardState();
}

class _RandomAllCardState extends State<_RandomAllCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(24),
          child: Container(
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppColors.shadowGlow,
            ),
            padding: const EdgeInsets.all(22),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 1.2,
                    ),
                  ),
                  child: const Icon(Icons.shuffle_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Random All',
                        style: AppTextStyles.h2.copyWith(
                          color: Colors.white,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Shuffle all questions randomly',
                        style: AppTextStyles.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      if (widget.progress != null && widget.progress!.last > 0) ...[
                        const SizedBox(height: 8),
                        _ProgressLine(
                          completed: widget.progress!.first,
                          total: widget.progress!.last,
                          color: Colors.white,
                          bgOpacity: 0.25,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterCard extends StatefulWidget {
  final String chapter;
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;
  final Map<String, dynamic>? persistedProgress;

  const _ChapterCard({
    required this.chapter,
    required this.accentColor,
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
    duration: const Duration(milliseconds: 120),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border, width: 1),
              boxShadow: AppColors.shadowSm,
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: widget.accentColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        SubjectDetailScreen.chapterDisplayNames[widget.chapter] ?? widget.chapter,
                        style: AppTextStyles.subheading,
                      ),
                      if (widget.progress != null && widget.progress!.last > 0) ...[
                        const SizedBox(height: 6),
                        _ProgressLine(
                          completed: widget.progress!.first,
                          total: widget.progress!.last,
                          color: widget.accentColor,
                          bgOpacity: 0.12,
                        ),
                      ],
                      if (widget.persistedProgress != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Correct: ${widget.persistedProgress!['correctAnswers'] ?? 0}  ·  '
                          'Wrong: ${widget.persistedProgress!['wrongAnswers'] ?? 0}',
                          style: AppTextStyles.caption.copyWith(fontSize: 10),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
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

class _HommeCard extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;

  const _HommeCard({required this.accentColor, required this.onTap, this.progress});

  @override
  State<_HommeCard> createState() => _HommeCardState();
}

class _HommeCardState extends State<_HommeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  widget.accentColor.withValues(alpha: 0.85),
                  widget.accentColor.withValues(alpha: 0.65),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: widget.accentColor.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 1.2,
                    ),
                  ),
                  child: const Icon(Icons.science_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Homme',
                        style: AppTextStyles.h2.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Premier chapitre — SVT',
                        style: AppTextStyles.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      if (widget.progress != null && widget.progress!.last > 0) ...[
                        const SizedBox(height: 8),
                        _ProgressLine(
                          completed: widget.progress!.first,
                          total: widget.progress!.last,
                          color: Colors.white,
                          bgOpacity: 0.25,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FemmeCard extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;

  const _FemmeCard({required this.accentColor, required this.onTap, this.progress});

  @override
  State<_FemmeCard> createState() => _FemmeCardState();
}

class _FemmeCardState extends State<_FemmeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFE91E63).withValues(alpha: 0.85),
                  const Color(0xFFE91E63).withValues(alpha: 0.65),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE91E63).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 1.2,
                    ),
                  ),
                  child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Femme',
                        style: AppTextStyles.h2.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Deuxième chapitre — SVT',
                        style: AppTextStyles.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      if (widget.progress != null && widget.progress!.last > 0) ...[
                        const SizedBox(height: 8),
                        _ProgressLine(
                          completed: widget.progress!.first,
                          total: widget.progress!.last,
                          color: Colors.white,
                          bgOpacity: 0.25,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProcreationCard extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;
  const _ProcreationCard({required this.accentColor, required this.onTap, this.progress});
  @override
  State<_ProcreationCard> createState() => _ProcreationCardState();
}

class _ProcreationCardState extends State<_ProcreationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 120),
  );
  @override
  void dispose() { _press.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF7C3AED).withValues(alpha: 0.85),
                  const Color(0xFF7C3AED).withValues(alpha: 0.65),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                  blurRadius: 12, offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1.2),
                  ),
                  child: const Icon(Icons.biotech_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Procreation', style: AppTextStyles.h2.copyWith(color: Colors.white, fontSize: 18)),
                      const SizedBox(height: 2),
                      Text('Troisieme chapitre - SVT', style: AppTextStyles.body.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                      if (widget.progress != null && widget.progress!.last > 0) ...[
                        const SizedBox(height: 8),
                        _ProgressLine(completed: widget.progress!.first, total: widget.progress!.last, color: Colors.white, bgOpacity: 0.25),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded, color: Colors.white.withValues(alpha: 0.8), size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrassageCard extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;

  const _BrassageCard({required this.accentColor, required this.onTap, this.progress});

  @override
  State<_BrassageCard> createState() => _BrassageCardState();
}

class _BrassageCardState extends State<_BrassageCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF0284C7).withValues(alpha: 0.85),
                  const Color(0xFF0284C7).withValues(alpha: 0.65),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 1.2,
                    ),
                  ),
                  child: const Icon(Icons.science_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Brassage',
                        style: AppTextStyles.h2.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Génétique — SVT',
                        style: AppTextStyles.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      if (widget.progress != null && widget.progress!.last > 0) ...[
                        const SizedBox(height: 8),
                        _ProgressLine(
                          completed: widget.progress!.first,
                          total: widget.progress!.last,
                          color: Colors.white,
                          bgOpacity: 0.25,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DiploidieCard extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onTap;
  final List<int>? progress;

  const _DiploidieCard({required this.accentColor, required this.onTap, this.progress});

  @override
  State<_DiploidieCard> createState() => _DiploidieCardState();
}

class _DiploidieCardState extends State<_DiploidieCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _press,
      builder: (context, child) {
        final scale = 1.0 - (_press.value * 0.04);
        return Transform.scale(scale: scale, child: child);
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _press.forward().then((_) => _press.reverse());
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF059669).withValues(alpha: 0.85),
                  const Color(0xFF059669).withValues(alpha: 0.65),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF059669).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 1.2,
                    ),
                  ),
                  child: const Icon(Icons.dns_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Diploidie',
                        style: AppTextStyles.h2.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Génétique — SVT',
                        style: AppTextStyles.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      if (widget.progress != null && widget.progress!.last > 0) ...[
                        const SizedBox(height: 8),
                        _ProgressLine(
                          completed: widget.progress!.first,
                          total: widget.progress!.last,
                          color: Colors.white,
                          bgOpacity: 0.25,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  final int completed;
  final int total;
  final Color color;
  final double bgOpacity;

  const _ProgressLine({
    required this.completed,
    required this.total,
    required this.color,
    this.bgOpacity = 0.12,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
    final percent = (fraction * 100).round();
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              backgroundColor: color.withValues(alpha: bgOpacity),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 4,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 36,
          child: Text(
            '$percent%',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
