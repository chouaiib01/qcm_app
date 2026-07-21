import 'package:flutter/material.dart';

/// Centralized page transitions for smooth, app-wide navigation.
class AppTransitions {
  AppTransitions._();

  /// Slide-from-right + fade. Use as primary route transition.
  static Route<T> slideFade<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Fade-only. Use for splash/loading transitions.
  static Route<T> fade<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        );
      },
    );
  }

  /// Scale-up + fade. Use for modal-feel destinations.
  static Route<T> scaleFade<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

/// Convenience push helpers so call sites stay clean.
extension AppNavigator on NavigatorState {
  Future<T?> pushSlideFade<T>(Widget page) => push(AppTransitions.slideFade<T>(page));
  Future<T?> pushFade<T>(Widget page) => push(AppTransitions.fade<T>(page));
  Future<T?> pushScaleFade<T>(Widget page) => push(AppTransitions.scaleFade<T>(page));
}
