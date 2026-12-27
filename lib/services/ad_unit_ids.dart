import 'package:flutter/foundation.dart';
import 'package:split_wise/services/app_config_service.dart';

class AdUnitIds {
  /// Set to `true` for testing with Google Official Test IDs.
  /// Flip to `false` before building a production release.
  static const bool useTestAds = true;

  static String get banner {
    if (useTestAds) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return 'ca-app-pub-3940256099942544/2934735716';
      }
      return 'ca-app-pub-3940256099942544/9214589741';
    }
    final remoteId = AppConfigService.instance.currentConfig.bannerAdUnitId.trim();
    if (remoteId.isNotEmpty) {
      return remoteId;
    }
    return 'ca-app-pub-1573463034475744/9663504386';
  }

  static String get interstitial {
    if (useTestAds) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return 'ca-app-pub-3940256099942544/4411468910';
      }
      return 'ca-app-pub-3940256099942544/1033173712';
    }
    final remoteId = AppConfigService.instance.currentConfig.interstitialAdUnitId.trim();
    if (remoteId.isNotEmpty) {
      return remoteId;
    }
    return 'ca-app-pub-1573463034475744/3842678989';
  }

  static String get rewarded {
    if (useTestAds) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return 'ca-app-pub-3940256099942544/1712485313';
      }
      return 'ca-app-pub-3940256099942544/5224354917';
    }
    final remoteId = AppConfigService.instance.currentConfig.rewardedAdUnitId.trim();
    if (remoteId.isNotEmpty) {
      return remoteId;
    }
    return 'ca-app-pub-1573463034475744/8318633121';
  }

  static String get rewardedInterstitial {
    if (useTestAds) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return 'ca-app-pub-3940256099942544/6978759866';
      }
      return 'ca-app-pub-3940256099942544/5354046379';
    }
    final remoteId = AppConfigService.instance.currentConfig.rewardedInterstitialAdUnitId.trim();
    if (remoteId.isNotEmpty) {
      return remoteId;
    }
    return 'ca-app-pub-1573463034475744/5706067173';
  }

  static String get native {
    if (useTestAds) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return 'ca-app-pub-3940256099942544/3986624511';
      }
      return 'ca-app-pub-3940256099942544/2247696110';
    }
    final remoteId = AppConfigService.instance.currentConfig.nativeAdUnitId.trim();
    if (remoteId.isNotEmpty) {
      return remoteId;
    }
    return 'ca-app-pub-1573463034475744/8127061436';
  }
}
