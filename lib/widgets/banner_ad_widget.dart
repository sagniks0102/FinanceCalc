import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../utils/ad_helper.dart';
import '../utils/app_settings.dart';
import '../utils/remote_config_service.dart';

/// Adaptive banner ad widget — fills the full screen width.
/// Height is determined automatically by the SDK based on screen size.
/// Shows nothing while loading or on failure.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  AdSize? _adSize;
  bool _isLoaded = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    AppSettings.instance.isPremium.addListener(_onPremiumChanged);
  }

  void _onPremiumChanged() {
    if (AppSettings.instance.isPremium.value) {
      _disposeAd();
      if (mounted) setState(() {});
    }
  }

  void _disposeAd() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _adSize = null;
    _isLoaded = false;
    _isLoading = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bannerAd == null && !_isLoading) {
      _isLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted && _bannerAd == null) {
            _loadAd();
          } else {
            _isLoading = false;
          }
        });
      });
    }
  }

  Future<void> _loadAd() async {
    await AdHelper.whenReady;
    if (!mounted ||
        AppSettings.instance.isPremium.value ||
        !RemoteConfigService.instance.showBannerAd) {
      _isLoading = false;
      return;
    }

    try {
      // Get the screen width in logical pixels
      final width = MediaQuery.sizeOf(context).width.truncate();

      // Request adaptive banner size for current orientation
      final adSize =
          await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);

      if (adSize == null ||
          !mounted ||
          AppSettings.instance.isPremium.value ||
          !RemoteConfigService.instance.showBannerAd) {
        _isLoading = false;
        if (adSize == null) {
          debugPrint('BannerAdWidget: Failed to get adaptive ad size');
        }
        return;
      }

      final banner = BannerAd(
        adUnitId: AdHelper.bannerAdUnitId,
        size: adSize,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted || AppSettings.instance.isPremium.value) {
              ad.dispose();
              _isLoading = false;
              return;
            }
            setState(() {
              _bannerAd = ad as BannerAd;
              _adSize = adSize;
              _isLoaded = true;
              _isLoading = false;
            });
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('BannerAdWidget: Failed to load — ${error.message}');
            ad.dispose();
            _isLoading = false;
            _isLoaded = false;
          },
        ),
      );

      await banner.load();
    } catch (e) {
      debugPrint('BannerAdWidget: Unexpected error loading ad — $e');
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    AppSettings.instance.isPremium.removeListener(_onPremiumChanged);
    _disposeAd();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppSettings.instance.isPremium,
      builder: (_, isPremium, __) {
        // Premium users or if remote config disabled: hide the banner completely
        if (isPremium || !RemoteConfigService.instance.showBannerAd) {
          return const SizedBox.shrink();
        }

        if (!_isLoaded || _bannerAd == null || _adSize == null) {
          return const SizedBox.shrink();
        }
        return SafeArea(
          child: SizedBox(
            width: _adSize!.width.toDouble(),
            height: _adSize!.height.toDouble(),
            child: AdWidget(ad: _bannerAd!),
          ),
        );
      },
    );
  }
}
