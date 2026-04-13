import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

/// Haptic feedback service
class HapticService {
  static final HapticService _instance = HapticService._internal();
  factory HapticService() => _instance;
  HapticService._internal();

  bool _hapticEnabled = true;

  void setHapticEnabled(bool enabled) {
    _hapticEnabled = enabled;
  }

  Future<void> light() async {
    if (!_hapticEnabled) return;
    try {
      if (await Vibration.hasVibrator() ?? false) {
        await Vibration.vibrate(duration: 10);
      }
    } catch (e) {
      debugPrint('Error with light haptic: $e');
    }
  }

  Future<void> medium() async {
    if (!_hapticEnabled) return;
    try {
      if (await Vibration.hasVibrator() ?? false) {
        await Vibration.vibrate(duration: 20);
      }
    } catch (e) {
      debugPrint('Error with medium haptic: $e');
    }
  }

  Future<void> heavy() async {
    if (!_hapticEnabled) return;
    try {
      if (await Vibration.hasVibrator() ?? false) {
        await Vibration.vibrate(duration: 50);
      }
    } catch (e) {
      debugPrint('Error with heavy haptic: $e');
    }
  }
}
