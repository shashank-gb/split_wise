import 'dart:convert';
import 'package:split_wise/models/app_user.dart';

class AppConfig {
  final bool enableBannerAd;
  final bool enableInterstitialAd;
  final bool enableRewardedAd;
  final bool enableRewardedInterstitialAd;
  final bool enableNativeAd;
  final int dailyFreeTxLimit;
  final int nativeAdInterval;
  final bool showBuyMeACoffee;
  final String buyMeACoffeeUrl;

  final String bannerAdUnitId;
  final String interstitialAdUnitId;
  final String rewardedAdUnitId;
  final String rewardedInterstitialAdUnitId;
  final String nativeAdUnitId;

  // Remote-configurable group & transaction limits (-1 means unlimited)
  final int freeMaxGroups;
  final int liteMaxGroups;
  final int proMaxGroups;
  final int freeMaxTxPerGroup;
  final int liteMaxTxPerGroup;
  final int proMaxTxPerGroup;
  final int maxActivityLogsPerGroup;

  const AppConfig({
    this.enableBannerAd = true,
    this.enableInterstitialAd = true,
    this.enableRewardedAd = true,
    this.enableRewardedInterstitialAd = true,
    this.enableNativeAd = true,
    this.dailyFreeTxLimit = 5,
    this.nativeAdInterval = 8,
    this.showBuyMeACoffee = true,
    this.buyMeACoffeeUrl = 'https://buymeacoffee.com/shashankgb',
    this.bannerAdUnitId = '',
    this.interstitialAdUnitId = '',
    this.rewardedAdUnitId = '',
    this.rewardedInterstitialAdUnitId = '',
    this.nativeAdUnitId = '',
    this.freeMaxGroups = 10,
    this.liteMaxGroups = 100,
    this.proMaxGroups = -1,
    this.freeMaxTxPerGroup = 100,
    this.liteMaxTxPerGroup = 500,
    this.proMaxTxPerGroup = -1,
    this.maxActivityLogsPerGroup = 20,
  });

  int maxGroupsForPlan(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.free:
        return freeMaxGroups;
      case SubscriptionPlan.lite:
        return liteMaxGroups;
      case SubscriptionPlan.pro:
        return proMaxGroups;
    }
  }

  int maxTxPerGroupForPlan(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.free:
        return freeMaxTxPerGroup;
      case SubscriptionPlan.lite:
        return liteMaxTxPerGroup;
      case SubscriptionPlan.pro:
        return proMaxTxPerGroup;
    }
  }

  factory AppConfig.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const AppConfig();
    return AppConfig(
      enableBannerAd: map['enableBannerAd'] as bool? ?? true,
      enableInterstitialAd: map['enableInterstitialAd'] as bool? ?? true,
      enableRewardedAd: map['enableRewardedAd'] as bool? ?? true,
      enableRewardedInterstitialAd: map['enableRewardedInterstitialAd'] as bool? ?? true,
      enableNativeAd: map['enableNativeAd'] as bool? ?? true,
      dailyFreeTxLimit: (map['dailyFreeTxLimit'] as num?)?.toInt() ?? 5,
      nativeAdInterval: (map['nativeAdInterval'] as num?)?.toInt() ?? 8,
      showBuyMeACoffee: map['showBuyMeACoffee'] as bool? ?? true,
      buyMeACoffeeUrl: (map['buyMeACoffeeUrl'] as String?) ?? 'https://buymeacoffee.com/shashankgb',
      bannerAdUnitId: (map['bannerAdUnitId'] as String?) ?? '',
      interstitialAdUnitId: (map['interstitialAdUnitId'] as String?) ?? '',
      rewardedAdUnitId: (map['rewardedAdUnitId'] as String?) ?? '',
      rewardedInterstitialAdUnitId: (map['rewardedInterstitialAdUnitId'] as String?) ?? '',
      nativeAdUnitId: (map['nativeAdUnitId'] as String?) ?? '',
      freeMaxGroups: (map['freeMaxGroups'] as num?)?.toInt() ?? 10,
      liteMaxGroups: (map['liteMaxGroups'] as num?)?.toInt() ?? 100,
      proMaxGroups: (map['proMaxGroups'] as num?)?.toInt() ?? -1,
      freeMaxTxPerGroup: (map['freeMaxTxPerGroup'] as num?)?.toInt() ?? 100,
      liteMaxTxPerGroup: (map['liteMaxTxPerGroup'] as num?)?.toInt() ?? 500,
      proMaxTxPerGroup: (map['proMaxTxPerGroup'] as num?)?.toInt() ?? -1,
      maxActivityLogsPerGroup: (map['maxActivityLogsPerGroup'] as num?)?.toInt() ?? 20,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'enableBannerAd': enableBannerAd,
      'enableInterstitialAd': enableInterstitialAd,
      'enableRewardedAd': enableRewardedAd,
      'enableRewardedInterstitialAd': enableRewardedInterstitialAd,
      'enableNativeAd': enableNativeAd,
      'dailyFreeTxLimit': dailyFreeTxLimit,
      'nativeAdInterval': nativeAdInterval,
      'showBuyMeACoffee': showBuyMeACoffee,
      'buyMeACoffeeUrl': buyMeACoffeeUrl,
      'bannerAdUnitId': bannerAdUnitId,
      'interstitialAdUnitId': interstitialAdUnitId,
      'rewardedAdUnitId': rewardedAdUnitId,
      'rewardedInterstitialAdUnitId': rewardedInterstitialAdUnitId,
      'nativeAdUnitId': nativeAdUnitId,
      'freeMaxGroups': freeMaxGroups,
      'liteMaxGroups': liteMaxGroups,
      'proMaxGroups': proMaxGroups,
      'freeMaxTxPerGroup': freeMaxTxPerGroup,
      'liteMaxTxPerGroup': liteMaxTxPerGroup,
      'proMaxTxPerGroup': proMaxTxPerGroup,
      'maxActivityLogsPerGroup': maxActivityLogsPerGroup,
    };
  }

  String toJson() => json.encode(toMap());

  factory AppConfig.fromJson(String source) {
    try {
      final map = json.decode(source) as Map<String, dynamic>?;
      return AppConfig.fromMap(map);
    } catch (_) {
      return const AppConfig();
    }
  }
}
