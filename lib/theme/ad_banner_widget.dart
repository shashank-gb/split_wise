import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:split_wise/services/ad_unit_ids.dart';
import 'package:split_wise/services/app_config_service.dart';
import 'package:split_wise/services/user_service.dart';

class AdBannerWidget extends StatefulWidget {
  const AdBannerWidget({super.key});

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadAd();
  }

  void _loadAd() async {
    if (kIsWeb || _bannerAd != null) return;

    if (!AppConfigService.instance.currentConfig.enableBannerAd) {
      debugPrint('AdDebug: Skipping AdaptiveBanner allocation due to AppConfig.');
      return;
    }

    final user = UserService.instance.currentUser;
    if (user != null && !user.showUiAds) {
      debugPrint('AdDebug: Skipping AdaptiveBanner allocation for plan ${user.effectivePlan.name}');
      return;
    }

    final width = MediaQuery.of(context).size.width.truncate();
    final adSize = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);

    if (adSize == null) return;

    _bannerAd = BannerAd(
      adUnitId: AdUnitIds.banner,
      request: const AdRequest(),
      size: adSize,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('AdDebug: AdaptiveBanner loaded successfully.');
          if (mounted) {
            setState(() {
              _isAdLoaded = true;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('AdDebug: AdaptiveBanner failed to load: code=${error.code}, message=${error.message}');
          ad.dispose();
          if (mounted) {
            setState(() {
              _isAdLoaded = false;
            });
          }
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AppConfigService.instance.currentConfig.enableBannerAd) {
      return const SizedBox.shrink();
    }

    final user = UserService.instance.currentUser;
    if (user != null && !user.showUiAds) {
      return const SizedBox.shrink();
    }

    if (kIsWeb || !_isAdLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      margin: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.center,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
