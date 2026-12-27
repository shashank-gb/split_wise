import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  static bool _isInitialized = false;

  /// Set to true for testing with Google Test Ad Unit IDs.
  /// Flip to false before generating a production Play Store release build.
  static const bool useTestAds = true;

  static Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      if (!kIsWeb) {
        await MobileAds.instance.initialize();
        _isInitialized = true;
      }
    } catch (e) {
      debugPrint('AdService initialization error: $e');
    }
  }

  static String get bannerAdUnitId {
    if (useTestAds) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return 'ca-app-pub-3940256099942544/2934735716';
      }
      return 'ca-app-pub-3940256099942544/9214589741';
    } else {
      return 'ca-app-pub-1573463034475744/9663504386';
    }
  }
}
