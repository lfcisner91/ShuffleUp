import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shuffleup/services/remote_config_service.dart';

/// Banner ad widget that displays an AdMob banner ad.
/// Automatically handles platform-specific ad unit IDs and test mode.
/// Uses Google's test ad unit IDs in debug/profile builds (kDebugMode).
/// Respects RemoteConfigService.showAds flag.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  // Production Ad Unit IDs
  static const String _iosProdAdUnitId = 'ca-app-pub-4083175896586859/8089313007';
  static const String _androidProdAdUnitId = 'ca-app-pub-4083175896586859/2701254957';

  // Google's official test Ad Unit IDs (always show test ads)
  static const String _iosTestAdUnitId = 'ca-app-pub-3940256099942544/2934735716';
  static const String _androidTestAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

  String get _adUnitId {
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;

    // Use test ad unit IDs in debug/profile builds (TestFlight uses profile mode)
    if (kDebugMode) {
      if (isIOS) return _iosTestAdUnitId;
      if (isAndroid) return _androidTestAdUnitId;
    } else {
      if (isIOS) return _iosProdAdUnitId;
      if (isAndroid) return _androidProdAdUnitId;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    // Don't load ads on web or if ads are disabled
    if (kIsWeb) return;

    _bannerAd = BannerAd(
      adUnitId: _adUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) {
            setState(() => _isAdLoaded = true);
          }
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAd failed to load: ${error.message}');
          ad.dispose();
          _bannerAd = null;
        },
        onAdOpened: (ad) => debugPrint('BannerAd opened'),
        onAdClosed: (ad) => debugPrint('BannerAd closed'),
      ),
    );

    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Don't show on web
    if (kIsWeb) return const SizedBox.shrink();

    // Check Remote Config flag
    final showAds = RemoteConfigService().showAds;
    if (!showAds) return const SizedBox.shrink();

    // Show placeholder while loading, then show ad
    if (!_isAdLoaded || _bannerAd == null) {
      return const SizedBox(height: 50);
    }

    return SafeArea(
      top: false,
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
