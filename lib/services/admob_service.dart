import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Wraps Google AdMob rewarded video ads for the daily-quota flow.
///
/// Pipeline:
///   1. [init]    - call once at app start.
///   2. [preload] - fetch an ad (12s timeout); call again after each show.
///   3. [show]    - display the preloaded ad. Resolves true ONLY when
///                onUserEarnedReward fires; resolves false for
///                dismiss / skip / fail / timeout.
///   4. [dispose] - release the cached ad on app shutdown.

/// Unit IDs are centralised here so flipping between test and
/// production is a one-line change.
class AdmobService {
  AdmobService._();
  static final AdmobService instance = AdmobService._();

  // ---- Ad Unit IDs ----
  // Test IDs (Google official - safe for development).
  // Replace with your real IDs from https://apps.admob.com/ before
  // publishing to the Play Store.
  static const String _androidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';  // Google test rewarded (always fills)
  static const String _iosRewardedId =
      'ca-app-pub-3940256099942544/1712485313';

  String get _unitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _iosRewardedId;
    }
    return _androidRewardedId;
  }

  bool _initialized = false;
  RewardedAd? _ad;

  /// Initialise the Mobile Ads SDK. Idempotent.
  Future<void> init() async {
    if (_initialized) return;
    await MobileAds.instance.initialize();
    _initialized = true;
    _log('AdMob SDK initialised');
  }

  /// Fetch a rewarded ad. Times out after 12s; on failure leaves
  /// [show] to retry on demand.
  Future<void> preload() async {
    if (!_initialized) await init();
    _disposeAd();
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
            _log('preload failed: $err');
            if (!completer.isCompleted) completer.completeError(err);
          },
        ),
      ),
    );
    try {
      await completer.future.timeout(const Duration(seconds: 12));
    } catch (_) {
      // Preload failed - show() will trigger another load.
      _ad = null;
    }
  }

  /// Display the preloaded rewarded ad.
  ///
  /// Returns true ONLY when the user has earned the reward
  /// (watched to the end). All other paths return false so the
  /// daily counter never increments on partial / failed views.
  Future<bool> show() async {
    if (_ad == null) {
      try {
        await preload();
      } catch (_) { return false; }
      if (_ad == null) return false;
    }
    final ad = _ad!;
    _ad = null; // consume the cached ad
    final outcome = Completer<bool>();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {},
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!outcome.isCompleted) outcome.complete(false);
      },
      onAdFailedToShowFullScreenContent: (a, err) {
        a.dispose();
        _log('show failed: $err');
        if (!outcome.isCompleted) outcome.complete(false);
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (a, reward) {
          if (!outcome.isCompleted) outcome.complete(true);
        },
      );
    } catch (e) {
      _log('show() threw: $e');
      if (!outcome.isCompleted) outcome.complete(false);
    }

    // Preload the next ad in the background.
    unawaited(preload());
    return outcome.future;
  }

  /// Release the cached ad. Call from app shutdown if needed.
  void dispose() {
    _disposeAd();
  }

  void _disposeAd() {
    try {
      _ad?.dispose();
    } catch (_) {}
    _ad = null;
  }

  /// Internal logger - silent in release builds.
  void _log(String message) {
    if (kDebugMode) debugPrint('[AdMob] $message');
  }
}