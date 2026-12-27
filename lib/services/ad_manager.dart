import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:split_wise/services/ad_unit_ids.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/services/user_service.dart';

class AdManager {
  static final AdManager instance = AdManager._();
  AdManager._();

  bool _isInitialized = false;

  InterstitialAd? _interstitialAd;
  bool _isInterstitialLoading = false;

  RewardedAd? _rewardedAd;
  bool _isRewardedLoading = false;

  RewardedInterstitialAd? _rewardedInterstitialAd;
  bool _isRewardedInterstitialLoading = false;

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      if (!kIsWeb) {
        await MobileAds.instance.initialize();
        _isInitialized = true;
        debugPrint('AdDebug: MobileAds SDK initialized successfully.');

        preloadInterstitial();
        preloadRewardedAd();
        preloadRewardedInterstitial();
      }
    } catch (e) {
      debugPrint('AdDebug: AdManager initialize error: $e');
    }
  }

  // ==========================================
  // 1. INTERSTITIAL AD
  // ==========================================
  void preloadInterstitial() {
    if (kIsWeb || _interstitialAd != null || _isInterstitialLoading) return;
    if (!AppConfigService.instance.currentConfig.enableInterstitialAd) return;
    _isInterstitialLoading = true;

    final id = AdUnitIds.interstitial;
    debugPrint('AdDebug: using ${AdUnitIds.useTestAds ? "TEST" : "PROD"} id for interstitial: $id');

    InterstitialAd.load(
      adUnitId: id,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoading = false;
          debugPrint('AdDebug: InterstitialAd loaded successfully.');
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialAd = null;
          _isInterstitialLoading = false;
          debugPrint('AdDebug: InterstitialAd failed to load: code=${error.code}, message=${error.message}');
        },
      ),
    );
  }

  void showInterstitial({VoidCallback? onDismissed}) {
    if (!AppConfigService.instance.currentConfig.enableInterstitialAd) {
      debugPrint('AdDebug: Skipping Interstitial Ad because enableInterstitialAd is false in AppConfig.');
      onDismissed?.call();
      return;
    }

    final user = UserService.instance.currentUser;
    if (user != null) {
      debugPrint('AdDebug: plan=${user.effectivePlan.name}, showUiAds=${user.showUiAds}, showRewardedAds=${user.showRewardedAds}');
      if (!user.showUiAds) {
        debugPrint('AdDebug: Skipping Interstitial Ad because showUiAds is false for plan ${user.effectivePlan.name}');
        onDismissed?.call();
        return;
      }
    }

    if (_interstitialAd == null) {
      debugPrint('AdDebug: InterstitialAd not ready. Bypassing gracefully.');
      onDismissed?.call();
      preloadInterstitial();
      return;
    }

    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('AdDebug: InterstitialAd dismissed.');
        ad.dispose();
        _interstitialAd = null;
        onDismissed?.call();
        preloadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdDebug: InterstitialAd failed to show: code=${error.code}, message=${error.message}');
        ad.dispose();
        _interstitialAd = null;
        onDismissed?.call();
        preloadInterstitial();
      },
    );

    debugPrint('AdDebug: Showing InterstitialAd...');
    _interstitialAd!.show();
  }

  // ==========================================
  // 2. REWARDED AD
  // ==========================================
  void preloadRewardedAd() {
    if (kIsWeb || _rewardedAd != null || _isRewardedLoading) return;
    if (!AppConfigService.instance.currentConfig.enableRewardedAd) return;
    _isRewardedLoading = true;

    final id = AdUnitIds.rewarded;
    debugPrint('AdDebug: using ${AdUnitIds.useTestAds ? "TEST" : "PROD"} id for rewarded: $id');

    RewardedAd.load(
      adUnitId: id,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isRewardedLoading = false;
          debugPrint('AdDebug: RewardedAd loaded successfully.');
        },
        onAdFailedToLoad: (LoadAdError error) {
          _rewardedAd = null;
          _isRewardedLoading = false;
          debugPrint('AdDebug: RewardedAd failed to load: code=${error.code}, message=${error.message}');
        },
      ),
    );
  }

  void showRewardedAd({
    required Function(RewardItem reward) onRewardEarned,
    VoidCallback? onDismissed,
  }) {
    if (!AppConfigService.instance.currentConfig.enableRewardedAd) {
      debugPrint('AdDebug: Bypassing Rewarded Ad because enableRewardedAd is false in AppConfig.');
      onRewardEarned(RewardItem(1, 'pdf_export'));
      onDismissed?.call();
      return;
    }

    final user = UserService.instance.currentUser;
    if (user != null) {
      debugPrint('AdDebug: plan=${user.effectivePlan.name}, showUiAds=${user.showUiAds}, showRewardedAds=${user.showRewardedAds}');
      if (!user.showRewardedAds) {
        debugPrint('AdDebug: Bypassing Rewarded Ad because showRewardedAds is false for plan ${user.effectivePlan.name}');
        onRewardEarned(RewardItem(1, 'pdf_export'));
        onDismissed?.call();
        return;
      }
    }

    if (_rewardedAd == null) {
      debugPrint('AdDebug: RewardedAd not ready. Bypassing gracefully.');
      onDismissed?.call();
      preloadRewardedAd();
      return;
    }

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('AdDebug: RewardedAd dismissed.');
        ad.dispose();
        _rewardedAd = null;
        onDismissed?.call();
        preloadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdDebug: RewardedAd failed to show: code=${error.code}, message=${error.message}');
        ad.dispose();
        _rewardedAd = null;
        onDismissed?.call();
        preloadRewardedAd();
      },
    );

    debugPrint('AdDebug: Showing RewardedAd...');
    _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        debugPrint('AdDebug: RewardedAd reward earned: amount=${reward.amount}, type=${reward.type}');
        onRewardEarned(reward);
      },
    );
  }

  // ==========================================
  // 3. REWARDED INTERSTITIAL AD
  // ==========================================
  void preloadRewardedInterstitial() {
    if (kIsWeb || _rewardedInterstitialAd != null || _isRewardedInterstitialLoading) return;
    if (!AppConfigService.instance.currentConfig.enableRewardedInterstitialAd) return;
    _isRewardedInterstitialLoading = true;

    final id = AdUnitIds.rewardedInterstitial;
    debugPrint('AdDebug: using ${AdUnitIds.useTestAds ? "TEST" : "PROD"} id for rewardedInterstitial: $id');

    RewardedInterstitialAd.load(
      adUnitId: id,
      request: const AdRequest(),
      rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedInterstitialAd = ad;
          _isRewardedInterstitialLoading = false;
          debugPrint('AdDebug: RewardedInterstitialAd loaded successfully.');
        },
        onAdFailedToLoad: (LoadAdError error) {
          _rewardedInterstitialAd = null;
          _isRewardedInterstitialLoading = false;
          debugPrint('AdDebug: RewardedInterstitialAd failed to load: code=${error.code}, message=${error.message}');
        },
      ),
    );
  }

  void showRewardedInterstitial({
    required Function(RewardItem reward) onRewardEarned,
    VoidCallback? onDismissed,
  }) {
    if (!AppConfigService.instance.currentConfig.enableRewardedInterstitialAd) {
      debugPrint('AdDebug: Bypassing Rewarded Interstitial Ad because enableRewardedInterstitialAd is false in AppConfig.');
      onRewardEarned(RewardItem(1, 'balances_view'));
      onDismissed?.call();
      return;
    }

    final user = UserService.instance.currentUser;
    if (user != null) {
      debugPrint('AdDebug: plan=${user.effectivePlan.name}, showUiAds=${user.showUiAds}, showRewardedAds=${user.showRewardedAds}');
      if (!user.showUiAds) {
        debugPrint('AdDebug: Bypassing Rewarded Interstitial Ad because showUiAds is false for plan ${user.effectivePlan.name}');
        onRewardEarned(RewardItem(1, 'balances_view'));
        onDismissed?.call();
        return;
      }
    }

    if (_rewardedInterstitialAd == null) {
      debugPrint('AdDebug: RewardedInterstitialAd not ready. Bypassing gracefully.');
      onDismissed?.call();
      preloadRewardedInterstitial();
      return;
    }

    _rewardedInterstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('AdDebug: RewardedInterstitialAd dismissed.');
        ad.dispose();
        _rewardedInterstitialAd = null;
        onDismissed?.call();
        preloadRewardedInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdDebug: RewardedInterstitialAd failed to show: code=${error.code}, message=${error.message}');
        ad.dispose();
        _rewardedInterstitialAd = null;
        onDismissed?.call();
        preloadRewardedInterstitial();
      },
    );

    debugPrint('AdDebug: Showing RewardedInterstitialAd...');
    _rewardedInterstitialAd!.show(
      onUserEarnedReward: (ad, reward) {
        debugPrint('AdDebug: RewardedInterstitialAd reward earned: amount=${reward.amount}, type=${reward.type}');
        onRewardEarned(reward);
      },
    );
  }
}
