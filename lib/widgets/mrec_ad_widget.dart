import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../utils/ad_helper.dart';
import '../utils/app_settings.dart';
import '../utils/remote_config_service.dart';

/// MREC (Medium Rectangle) banner ad widget — size 300x250.
class MrecAdWidget extends StatefulWidget {
  const MrecAdWidget({super.key});

  @override
  State<MrecAdWidget> createState() => _MrecAdWidgetState();
}

class _MrecAdWidgetState extends State<MrecAdWidget> {
  BannerAd? _mrecAd;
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
    _mrecAd?.dispose();
    _mrecAd = null;
    _isLoaded = false;
    _isLoading = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mrecAd == null && !_isLoading) {
      _isLoading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted && _mrecAd == null) {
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
      final ad = BannerAd(
        adUnitId: AdHelper.bannerAdUnitId,
        size: AdSize.mediumRectangle,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (loadedAd) {
            if (!mounted || AppSettings.instance.isPremium.value) {
              loadedAd.dispose();
              _isLoading = false;
              return;
            }
            setState(() {
              _mrecAd = loadedAd as BannerAd;
              _isLoaded = true;
              _isLoading = false;
            });
          },
          onAdFailedToLoad: (failedAd, error) {
            debugPrint('MrecAdWidget: Failed to load — ${error.message}');
            failedAd.dispose();
            _isLoading = false;
            _isLoaded = false;
          },
        ),
      );

      await ad.load();
    } catch (e) {
      debugPrint('MrecAdWidget: Unexpected error loading ad — $e');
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

        if (!_isLoaded || _mrecAd == null) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 300,
              height: 250,
              child: AdWidget(ad: _mrecAd!),
            ),
          ),
        );
      },
    );
  }
}
