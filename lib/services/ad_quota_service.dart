import 'package:shared_preferences/shared_preferences.dart';

/// Daily rewarded-ad quota (default: 2 ads/day).
///
/// All persistence is local (SharedPreferences) — no Firebase involvement.
class AdQuotaService {
  AdQuotaService._();
  static final AdQuotaService instance = AdQuotaService._();

  static const int dailyTarget = 2;
  // Change here if we ever decide to require
 // 3 or 4 ads per day.
  static const String _kCount = 'ad_quota_count';
  static const String _kDate = 'ad_quota_date';

  int _adsWatchedToday = 0;

  /// Read once at app start.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayKey();
    final savedDate = prefs.getString(_kDate);
    if (savedDate != today) {
      _adsWatchedToday = 0;
      await prefs.setInt(_kCount, 0);
      await prefs.setString(_kDate, today);
    } else {
      _adsWatchedToday = prefs.getInt(_kCount) ?? 0;
    }
  }

  /// Called by Home Screen after a successful rewarded-ad completion.
  Future<void> recordAdWatched() async {
    if (_adsWatchedToday >= dailyTarget) return;
    _adsWatchedToday += 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kCount, _adsWatchedToday);
    await prefs.setString(_kDate, _todayKey());
  }

  /// Test-only / debug menu helper.
  Future<void> reset() async {
    _adsWatchedToday = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kCount, 0);
    await prefs.setString(_kDate, _todayKey());
  }

  int get adsWatchedToday => _adsWatchedToday;
  int get remaining => (dailyTarget - _adsWatchedToday).clamp(0, dailyTarget);
  double get progress => (adsWatchedToday / dailyTarget).clamp(0.0, 1.0);
  bool get isCompleteToday => _adsWatchedToday >= dailyTarget;


  String _two(int v) => v.toString().padLeft(2, '0');

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${_two(n.month)}-${_two(n.day)}';
  }
}
