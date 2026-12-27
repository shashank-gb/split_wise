import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_wise/services/ad_unit_ids.dart';
import 'package:split_wise/services/app_config_service.dart';

class AdFrequencyManager {
  static final AdFrequencyManager instance = AdFrequencyManager._();
  AdFrequencyManager._();

  static const String _keyLastResetDate = 'ad_last_reset_date';
  static const String _keyDailyCount = 'ad_daily_transaction_count';

  int get dailyFreeLimit => AdUnitIds.useTestAds
      ? 1
      : AppConfigService.instance.currentConfig.dailyFreeTxLimit;

  Future<bool> recordTransactionAndShouldShowInterstitial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final lastResetDate = prefs.getString(_keyLastResetDate) ?? '';

      int count = prefs.getInt(_keyDailyCount) ?? 0;

      if (todayStr != lastResetDate) {
        count = 0;
        await prefs.setString(_keyLastResetDate, todayStr);
        await prefs.setInt(_keyDailyCount, 0);
      }

      count += 1;
      await prefs.setInt(_keyDailyCount, count);

      final limit = dailyFreeLimit;
      final bool shouldShow = count > limit;
      debugPrint('AdDebug: count=$count, limit=$limit, show=$shouldShow');

      return shouldShow;
    } catch (e) {
      debugPrint('AdDebug: AdFrequencyManager error: $e');
      return false;
    }
  }
}
