import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Rounded soft input field with animated purple focus border.
class PremiumTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool isPassword;
  final bool enabled;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<bool>? onFocusChange;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;

  const PremiumTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.isPassword = false,
    this.enabled = true,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.onSubmitted,
    this.onFocusChange,
    this.onChanged,
    this.onTap,
  });

  @override
  State<PremiumTextField> createState() => _PremiumTextFieldState();
}

class _PremiumTextFieldState extends State<PremiumTextField> {
  final FocusNode _focus = FocusNode();
  bool _obscured = true;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!mounted) return;
      setState(() => _hasFocus = _focus.hasFocus);
      widget.onFocusChange?.call(_focus.hasFocus);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.purple600;
    final borderColor = _hasFocus ? accent : AppTheme.border;
    final iconColor = _hasFocus ? accent : AppTheme.textMuted;

    return AnimatedContainer(
      duration: AppTheme.durNormal,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: _hasFocus ? AppTheme.purple50 : AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        border: Border.all(
          color: borderColor,
          width: _hasFocus ? 1.6 : 1,
        ),
        boxShadow: _hasFocus
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.isPassword && _obscured,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        enabled: widget.enabled,
        onSubmitted: widget.onSubmitted,
        onChanged: widget.onChanged,
        onTap: widget.onTap,
        style: AppTheme.bodyBold.copyWith(fontSize: 15),
        cursorColor: accent,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: AppTheme.body.copyWith(
            color: AppTheme.textMuted,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 16, right: 10),
            child: Icon(widget.icon, color: iconColor, size: 20),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          suffixIcon: widget.isPassword
              ? IconButton(
                  onPressed: () => setState(() => _obscured = !_obscured),
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: AppTheme.textMuted,
                    size: 20,
                  ),
                )
              : null,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 18,
          ),
        ),
      ),
    );
  }
}
