import 'package:flutter/material.dart';
import '../constants/app_theme.dart';

enum OptionState { idle, correct, wrong, disabled }

class OptionButton extends StatelessWidget {
  final String letter;
  final String text;
  final OptionState state;
  final VoidCallback? onTap;

  const OptionButton({
    super.key,
    required this.letter,
    required this.text,
    required this.state,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Pick colors based on state
    Color bg, border, textColor, letterColor;

    switch (state) {
      case OptionState.correct:
        bg = AppTheme.correct.withOpacity(0.15);
        border = AppTheme.correct;
        textColor = AppTheme.correct;
        letterColor = AppTheme.correct;
        break;
      case OptionState.wrong:
        bg = AppTheme.wrong.withOpacity(0.15);
        border = AppTheme.wrong;
        textColor = AppTheme.wrong;
        letterColor = AppTheme.wrong;
        break;
      case OptionState.disabled:
        bg = AppTheme.surface;
        border = AppTheme.cardBorder;
        textColor = AppTheme.textMuted;
        letterColor = AppTheme.textMuted;
        break;
      default: // idle
        bg = AppTheme.surface;
        border = AppTheme.cardBorder;
        textColor = AppTheme.textPrimary;
        letterColor = AppTheme.correct;
    }

    return GestureDetector(
      onTap: state == OptionState.idle ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            // Letter label (A, B, C, D)
            Text(
              letter,
              style: TextStyle(
                color: letterColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 12),
            // Answer text
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            // Icon for correct/wrong
            if (state == OptionState.correct)
              const Icon(Icons.check_circle, color: AppTheme.correct, size: 18),
            if (state == OptionState.wrong)
              const Icon(Icons.cancel, color: AppTheme.wrong, size: 18),
          ],
        ),
      ),
    );
  }
}