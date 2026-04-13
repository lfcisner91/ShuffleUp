import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

/// Audio service for playing sound effects
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  AudioPlayer? _player;
  bool _soundEnabled = true;

  AudioPlayer _getPlayer() {
    _player ??= AudioPlayer();
    return _player!;
  }

  void setSoundEnabled(bool enabled) {
    _soundEnabled = enabled;
  }

  Future<void> playDiceRoll() async {
    if (!_soundEnabled) {
      debugPrint('🔇 Sound disabled, skipping dice roll');
      return;
    }
    try {
      debugPrint('🎵 Playing dice roll sound...');
      final player = AudioPlayer();
      await player.setSource(AssetSource('audio/Dices-Rolling-ShuffleupV2.mp3'));
      await player.resume();
      debugPrint('🎵 Dice roll sound started');
    } catch (e) {
      debugPrint('Error playing dice roll sound: $e');
    }
  }

  /// Card draw sound intentionally disabled.
  Future<void> playCardDraw() async {
    return;
  }

  Future<void> playCardShuffle() async {
    if (!_soundEnabled) return;
    try {
      debugPrint('🃏 Card shuffle sound');
    } catch (e) {
      debugPrint('Error playing card shuffle sound: $e');
    }
  }

  Future<void> playTimerBeep() async {
    if (!_soundEnabled) return;
    try {
      debugPrint('⏰ Timer beep sound');
    } catch (e) {
      debugPrint('Error playing timer beep sound: $e');
    }
  }

  /// Plays the timer alarm sound when the countdown completes.
  Future<void> playTimerAlarm() async {
    if (!_soundEnabled) return;
    try {
      debugPrint('🎵 Playing timer alarm sound...');
      final player = _getPlayer();
      await player.stop();
      await player.setSource(AssetSource('audio/Times-Up-ShuffleupV2.mp3'));
      await player.resume();
      debugPrint('🎵 Timer alarm sound started');
    } catch (e) {
      debugPrint('Error playing timer alarm sound: $e');
    }
  }

  /// Stops the timer alarm sound.
  Future<void> stopTimerAlarm() async {
    try {
      await _player?.stop();
      debugPrint('🔇 Timer alarm stopped');
    } catch (e) {
      debugPrint('Error stopping timer alarm sound: $e');
    }
  }

  Future<void> playScoreUpdate() async {
    if (!_soundEnabled) return;
    try {
      debugPrint('📊 Score update sound');
    } catch (e) {
      debugPrint('Error playing score update sound: $e');
    }
  }

  /// Plays the winning sound when someone hits the target score in Score Keeper.
  Future<void> playScoreWin() async {
    if (!_soundEnabled) {
      debugPrint('🔇 Sound disabled, skipping score win');
      return;
    }
    try {
      debugPrint('🏆 Playing score win sound...');
      final player = AudioPlayer();
      await player.play(AssetSource('audio/You-win-Shuffleup.mp3'));
      debugPrint('🏆 Score win sound started');
    } catch (e) {
      debugPrint('Error playing score win sound: $e');
    }
  }

  void dispose() {
    _player?.dispose();
  }
}
