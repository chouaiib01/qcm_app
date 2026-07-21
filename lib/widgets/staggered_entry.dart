import 'package:flutter/material.dart';

/// Generic staggered fade+slide entry helper. Wrap any widget to
/// animate it in with a configurable delay.
class StaggeredEntry extends StatefulWidget {
  final int delayMs;
  final Duration duration;
  final Widget child;
  final Offset slideOffset;

  const StaggeredEntry({
    super.key,
    required this.delayMs,
    required this.child,
    this.duration = const Duration(milliseconds: 600),
    this.slideOffset = const Offset(0, 0.15),
  });

  @override
  State<StaggeredEntry> createState() => _StaggeredEntryState();
}

class _StaggeredEntryState extends State<StaggeredEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: widget.slideOffset,
    end: Offset.zero,
  ).animate(_fade);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
