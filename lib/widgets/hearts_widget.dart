import 'package:flutter/material.dart';
import '../constants/app_theme.dart';

class HeartsWidget extends StatelessWidget {
  final int hearts;
  final int maxHearts;

  const HeartsWidget({
    super.key,
    required this.hearts,
    this.maxHearts = 5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: hearts > 0
              ? AppTheme.wrong.withOpacity(0.4)
              : AppTheme.wrong,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxHearts, (i) {
          final filled = i < hearts;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              filled ? '❤️' : '🖤',
              style: TextStyle(
                fontSize: 14,
                color: filled
                    ? AppTheme.wrong
                    : AppTheme.textMuted,
              ),
            ),
          );
        }),
      ),
    );
  }
}