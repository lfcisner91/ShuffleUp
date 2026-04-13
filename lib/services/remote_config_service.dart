import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

/// Remote Config service for feature flags
class RemoteConfigService {
  static final RemoteConfigService _instance = RemoteConfigService._internal();
  factory RemoteConfigService() => _instance;
  RemoteConfigService._internal();

  late FirebaseRemoteConfig _remoteConfig;
  bool _initialized = false;

  /// Initialize Remote Config
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _remoteConfig = FirebaseRemoteConfig.instance;
      
      await _remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ));

      await _remoteConfig.setDefaults({
        'showAds': true,
      });

      await _remoteConfig.fetchAndActivate();
      _initialized = true;
    } catch (e) {
      debugPrint('Error initializing Remote Config: $e');
    }
  }

  /// Check if ads should be shown
  bool get showAds {
    try {
      return _remoteConfig.getBool('showAds');
    } catch (e) {
      debugPrint('Error getting showAds: $e');
      return true;
    }
  }
}
