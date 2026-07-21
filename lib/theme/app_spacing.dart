import 'package:flutter/material.dart';

/// Centralized spacing, radius and motion tokens.
class AppSpacing {
  AppSpacing._();

  // ── Spacing scale (multiples of 4) ─────────────────
  static const double xxs  = 2;
  static const double xs   = 4;
  static const double sm   = 8;
  static const double md   = 12;
  static const double lg   = 16;
  static const double xl   = 20;
  static const double xxl  = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double giant = 48;
  static const double mega = 64;

  // ── Aliases for readability ─────────────────────────
  static const double space1  = xs;
  static const double space2  = sm;
  static const double space3  = md;
  static const double space4  = lg;
  static const double space5  = xl;
  static const double space6  = xxl;
  static const double space7  = xxxl;
  static const double space8  = huge;
  static const double space10 = giant;
  static const double space12 = mega;

  // ── Radii ──────────────────────────────────────────
  static const double radiusSm   = 8;
  static const double radiusMd   = 14;
  static const double radiusLg   = 20;
  static const double radiusXl   = 28;
  static const double radiusXxl  = 36;
  static const double radiusPill = 999;

  // ── Padding presets (drop-in EdgeInsets) ───────────
  static const EdgeInsets pageH  = EdgeInsets.symmetric(horizontal: xxl);
  static const EdgeInsets pageHV = EdgeInsets.symmetric(horizontal: xxl, vertical: xxl);
  static const EdgeInsets card   = EdgeInsets.all(lg);

  // ── Motion durations ───────────────────────────────
  static const Duration durFast   = Duration(milliseconds: 180);
  static const Duration durNormal = Duration(milliseconds: 280);
  static const Duration durSlow   = Duration(milliseconds: 500);
  static const Duration durXSlow  = Duration(milliseconds: 800);
}