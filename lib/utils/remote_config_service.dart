import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class RemoteConfigService {
  static final RemoteConfigService instance = RemoteConfigService._internal();

  RemoteConfigService._internal();

  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  bool _defaultsApplied = false;

  Future<void> initialize() async {
    try {
      await _remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ));

      await _remoteConfig.setDefaults(const {
        'show_banner_ad': true,
        'show_interstitial_ad': true,
      });
      _defaultsApplied = true;

      await _remoteConfig.fetchAndActivate();
    } catch (e) {
      debugPrint('RemoteConfigService: Failed to initialize — $e');
    }
  }

  bool get showBannerAd =>
      _defaultsApplied ? _remoteConfig.getBool('show_banner_ad') : true;

  bool get showInterstitialAd =>
      _defaultsApplied ? _remoteConfig.getBool('show_interstitial_ad') : true;
}
