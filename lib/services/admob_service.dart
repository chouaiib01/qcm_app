import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Wraps AdMob rewarded video ads.
///
/// Pipeline:
///   1. [init]     - call once at app start.
///   2. [preload]  - fetch an ad (10s timeout); call again after each show.
///   3. [show]     - display the preloaded ad; resolves true ONLY when
///                   the user has earned the reward (watched to the end).
///                   Resolves false for dismiss / skip / fail / timeout.
class AdmobService {
  AdmobService._();
  static final AdmobService instance = AdmobService._();

  // TODO replace with your real AdMob unit IDs before publishing.
  // These are Google TEST IDs - safe, but ALWAYS show real ads in production.
  static const String _androidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _iosRewardedId =
      'ca-app-pub-3940256099942544/1712485313';

  String get _unitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) return _iosRewardedId;
    return _androidRewardedId;
  }

  bool _initialized = false;
  RewardedAd? _ad;

  Future<void> init() async {
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
  }

  Future<void> preload() async {
    if (!_initialized) await init();
    _ad?.dispose();
    _ad = null;
    final completer = Completer<RewardedAd>();
    unawaited(
      RewardedAd.load(
        adUnitId: _unitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _ad = ad;
            if (!completer.isCompleted) completer.complete(ad);
          },
          onAdFailedToLoad: (err) {
            if (!completer.isCompleted) completer.completeError(err);
          },
        ),
      ),
    );
    try {
      await completer.future.timeout(const Duration(seconds: 12));
    } catch (_) {
      // Preload failed - show() will trigger another load.
    }
  }

  /// Display the preloaded rewarded ad.
  ///
  /// Returns true ONLY when the user watched enough of the video to
  /// earn the reward. Dismissed / skipped / failed ads return false so
  /// the daily counter never increments on partial views.
  Future<bool> show() async {
    if (_ad == null) {
      await preload();
      if (_ad == null) return false;
    }
    final ad = _ad!;
    _ad = null;
    final outcome = Completer<bool>();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {},
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!outcome.isCompleted) outcome.complete(false);
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        a.dispose();
        debugPrint('[AdMob] show failed: $err');
        if (!outcome.isCompleted) outcome.complete(false);
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (a, reward) {
          if (!outcome.isCompleted) outcome.complete(true);
        },
      );
    } catch (_) {
      if (!outcome.isCompleted) outcome.complete(false);
    }

    return outcome.future;
  }
}
