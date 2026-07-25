import 'dart:async';

import 'package:flutter/foundation.dart';

import 'ad_quota_service.dart';
import 'admob_service.dart';

/// Trigger contexts that may justify an automatic rewarded ad.
///
/// Each trigger carries a hint about how valuable the moment is -
/// the service uses this to decide when to actually serve the ad.
enum AdTrigger {
  /// Lightweight in-app navigation (e.g. switching tabs).
  /// Rarely triggers an ad - needs both fresh cooldown + low-quota state.
  navigation,

  /// The user just opened a subject from the Home screen.
  /// Worth one ad attempt per cooldown window.
  subjectOpened,

  /// The user is starting a quiz / batch flow.
  /// Highest-priority moment - they are engaged and the ad won't
  /// interrupt anything time-sensitive. This is the primary moment
  /// the service uses to enforce the remaining quota.
  quizStarted,

  /// The user just finished a quiz.
  /// Natural break point - fair enforcement moment.
  quizCompleted,

  /// The user is back on the Home screen after some activity.
  /// Good moment to enforce any remaining quota.
  homeResumed,
}

/// Where the [AdEnforcementService.showAd] call originated from.
enum AdSource {
  manual,
  auto,
}

/// Singleton that decides when to serve a rewarded ad so every user
/// watches exactly [AdQuotaService.dailyTarget] ads per calendar day
/// without making the experience annoying.
///
/// Rules implemented here:
///
///  * A rewarded ad is **only** counted if [AdmobService.show] returns
///    true (i.e. onUserEarnedReward fired). Skipped / failed / closed
///    ads do not increment the daily quota - that logic already lives
///    in [AdmobService] and [AdQuotaService].
///  * Once [AdQuotaService.isCompleteToday] is true, every public
///    method short-circuits - no further ads are served for the day.
///  * Automatic enforcement obeys a cooldown window
///    ([autoCooldown]) so the user is never spammed - even if they tap
///    rapidly between screens.
///  * Triggers with low value ([AdTrigger.navigation]) are mostly
///    ignored; the service reserves the quota for moments the user is
///    engaged (quiz, subject open).
///  * A single in-flight show() is guarded by a lock
///    so concurrent triggers cannot cause duplicate ads.
class AdEnforcementService {
  AdEnforcementService._();
  static final AdEnforcementService instance = AdEnforcementService._();

  // ---- Configuration ----

  /// Minimum time between two automatic ads. Manual (user-initiated)
  /// ads bypass this cooldown.
  static const Duration autoCooldown = Duration(minutes: 4);

  /// Minimum time between two automatic ads when the user is engaged
  /// (quiz started / completed). Slightly shorter than [autoCooldown]
  /// so we still enforce the quota in a single session if the user
  /// stalls on a quiz.
  static const Duration engagedCooldown = Duration(minutes: 2);

  // ---- State ----

  /// The instant we last served an automatic rewarded ad.
  DateTime? _lastAutoAdAt;

  /// True while a show() call is currently in flight. Prevents
  /// double-firing when two triggers arrive in quick succession.
  Future<bool>? _inflight;

  bool _initialized = false;

  // ---- Public API ----

  /// Wire up to [AdQuotaService]. Safe to call multiple times.
  Future<void> initialize() async {
    _initialized = true;
    _log('AdEnforcementService initialised');
  }

  /// True when the user has already completed their daily quota.
  /// Calling any enforcement method while this is true is a no-op.
  bool get hasCompletedDailyQuota =>
      _initialized && AdQuotaService.instance.isCompleteToday;

  /// True when an automatic rewarded ad is currently allowed to be
  /// served (cooldown elapsed, no ad in flight, quota not complete).
  bool get canShowAutomaticAd {
    if (!_initialized || hasCompletedDailyQuota || _inflight != null) return false;
    if (_lastAutoAdAt == null) return true;
    return DateTime.now().difference(_lastAutoAdAt!) >= autoCooldown;
  }

  /// Called by the Home / Quiz / Chapter screens whenever the user does
  /// something that COULD justify a rewarded ad. Returns true if an ad
  /// was actually served (and the reward earned).
  Future<bool> onInteraction(AdTrigger trigger) async {
    if (!_initialized || hasCompletedDailyQuota || !_shouldAttempt(trigger)) return false;
    return _show(source: AdSource.auto, preferredTrigger: trigger);
  }

  /// Manual path - invoked when the user explicitly taps the
  /// Watch Ad button on the Home card. Bypasses the cooldown and the
  /// trigger heuristics, but still respects the daily quota.
  Future<bool> showManualAd() async {
    if (!_initialized || hasCompletedDailyQuota) return false;
    return _show(source: AdSource.manual, preferredTrigger: AdTrigger.homeResumed);
  }

  // ---- Internals ----

  /// Returns whether this trigger at the current moment is worth an
  /// automatic ad attempt. Cheap, synchronous, side-effect free.
  bool _shouldAttempt(AdTrigger trigger) {
    if (_inflight != null) return false;

    final remaining = AdQuotaService.instance.remaining;
    if (remaining <= 0) return false;

    final now = DateTime.now();
    if (_lastAutoAdAt != null) {
      final since = now.difference(_lastAutoAdAt!);
      final minGap = (trigger == AdTrigger.quizStarted ||
              trigger == AdTrigger.quizCompleted)
          ? engagedCooldown
          : autoCooldown;
      if (since < minGap) return false;
    }

    switch (trigger) {
      case AdTrigger.quizStarted:
      case AdTrigger.quizCompleted:
        return true;

      case AdTrigger.subjectOpened:
      case AdTrigger.homeResumed:
        if (_lastAutoAdAt == null) return true;
        return now.difference(_lastAutoAdAt!) >= autoCooldown;

      case AdTrigger.navigation:
        return false;
    }
  }

  /// The single funnel that actually shows an ad and updates state.
  /// Returns true only when the user earned the reward.
  Future<bool> _show({required AdSource source, required AdTrigger preferredTrigger}) async {
    if (_inflight != null) {
      _log('show() skipped - another ad is already in flight');
      return false;
    }

    final c = Completer<bool>();
    _inflight = c.future;

    bool rewarded = false;
    try {
      rewarded = await AdmobService.instance.show();
      if (rewarded && _initialized) {
        await AdQuotaService.instance.recordAdWatched();
      }
    } catch (e) {
      _log('show() threw: \$e\n\$st');
    } finally {
      if (source == AdSource.auto && rewarded) {
        _lastAutoAdAt = DateTime.now();
      }
      _inflight = null;
      if (!c.isCompleted) c.complete(rewarded);
    }

    _log('show($source, trigger=$preferredTrigger) - rewarded=$rewarded');
    return rewarded;
  }

  /// For tests / debug menu: reset the cooldown clock.
  void resetCooldownForTest() {
    _lastAutoAdAt = null;
    _inflight = null;
  }

  void _log(String message) {
    if (kDebugMode) debugPrint('[AdEnforcement] $message');
  }
}
