# Fix: Challenges Nav & Deprecation Warnings

## Problem 1: Challenges nav item routes to login for guests

**File:** `lib/screens/home_screen.dart:165-177`

**Root cause:** The `_onNavTap` handler for index 1 (Challenges) checks `if (_student == null)` and redirects guest users to the login screen instead of navigating to the FriendsScreen (which contains both friends and challenges tabs). This means the Challenges button silently redirects to login with a visual flicker (`_navIndex` briefly changes from 0→1→0).

**Fix:** Remove the `_student == null` guard so the Challenges item always navigates to `FriendsScreen`, regardless of auth state.

**Changed from:**
```dart
case 1:
  if (_student == null) {
    setState(() => _navIndex = 0);
    _goToLogin();
  } else {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const FriendsScreen(),
      ),
    ).then((_) => setState(() => _navIndex = 0));
  }
  break;
```

**Changed to:**
```dart
case 1:
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const FriendsScreen(),
    ),
  ).then((_) => setState(() => _navIndex = 0));
  break;
```

## Problem 2: Deprecated `.withOpacity()` calls in welcome_screen.dart

**File:** `lib/screens/welcome_screen.dart`

**Root cause:** `Color.withOpacity()` is deprecated in Flutter 3.44+. All 7 occurrences must be replaced with `.withValues(alpha: X)`.

**Affected lines:**
- 222: `AppColors.purple400.withOpacity(0.30)` → `AppColors.purple400.withValues(alpha: 0.30)`
- 223: `AppColors.purple400.withOpacity(0.0)` → `AppColors.purple400.withValues(alpha: 0.0)`
- 452: `item.color.withOpacity(0.15)` → `item.color.withValues(alpha: 0.15)`
- 650: `AppColors.purple200.withOpacity(0.35)` → `AppColors.purple200.withValues(alpha: 0.35)`
- 656: `AppColors.purple100.withOpacity(0.55)` → `AppColors.purple100.withValues(alpha: 0.55)`
- 662: `AppColors.purple50.withOpacity(0.9)` → `AppColors.purple50.withValues(alpha: 0.9)`
- 702: `color.withOpacity(0)` → `color.withValues(alpha: 0)`

**Note:** The `math.pi` constant reference on line 651 remains unchanged from `math.pi * 2`.

## Problem 3: Deprecated `.withOpacity()` calls across all other files

**Files affected (126+ occurrences):** Every file using `.withOpacity()`.

**Fix:** Replace each `.withOpacity(X)` with `.withValues(alpha: X)`.

Key files:
- `lib/screens/auth_loading_screen.dart` (5 occurrences)
- `lib/screens/challenge_history_screen.dart` (5)
- `lib/screens/challenge_quiz_screen.dart` (7)
- `lib/screens/challenge_results_screen.dart` (9)
- `lib/screens/challenge_setup_screen.dart` (6)
- `lib/screens/edit_profile_screen.dart` (1)
- `lib/screens/friend_leaderboard_screen.dart` (4)
- `lib/screens/friends_screen.dart` (4)
- `lib/screens/home_screen.dart` (14)
- `lib/screens/leaderboard_screen.dart` (3)
- `lib/screens/login_screen.dart` (4)
- `lib/screens/profile_screen.dart` (9)
- `lib/screens/profile_setup_screen.dart` (3)
- `lib/screens/progress_screen.dart` (5)
- `lib/screens/quiz_complete_screen.dart` (4)
- `lib/screens/quiz_screen.dart` (3)
- `lib/screens/results_screen.dart` (6)
- `lib/screens/settings_screen.dart` (3)
- `lib/screens/splash_screen.dart` (2)
- `lib/screens/welcome_screen.dart` (7) — already listed above
- `lib/theme/app_buttons.dart` (3)
- `lib/theme/app_cards.dart` (7)
- `lib/widgets/option_button.dart` (3)
- `lib/widgets/premium_stat_card.dart` (1)
- `lib/widgets/premium_text_field.dart` (1)
- `lib/widgets/professor_nova_widget.dart` (6)
- `lib/widgets/speech_bubble.dart` (2)
- `lib/widgets/subject_card.dart` (3)
- `lib/widgets/staggered_entry.dart` (0 — if exists)
