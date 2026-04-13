import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shuffleup/models/user_model.dart';
import 'package:shuffleup/services/user_service.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/services/haptic_service.dart';

/// User provider for managing user state
class UserProvider extends ChangeNotifier {
  final UserService _userService = UserService();
  final AudioService _audioService = AudioService();
  final HapticService _hapticService = HapticService();

  UserModel? _currentUser;
  bool _isLoading = false;

  /// Global preference flags (default to enabled).
  bool _soundEffectsEnabled = true;
  bool _hapticEnabled = true;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  bool get soundEffectsEnabled => _soundEffectsEnabled;
  bool get hapticEnabled => _hapticEnabled;

  UserProvider() {
    _audioService.setSoundEnabled(_soundEffectsEnabled);
    _hapticService.setHapticEnabled(_hapticEnabled);
  }

  Future<void> setSoundEffectsEnabled(bool enabled) async {
    _soundEffectsEnabled = enabled;
    _audioService.setSoundEnabled(enabled);

    final settings = _currentUser?.settings;
    if (settings != null) {
      await updateSettings(settings.copyWith(soundEnabled: enabled));
    } else {
      notifyListeners();
    }
  }

  Future<void> setHapticEnabled(bool enabled) async {
    _hapticEnabled = enabled;
    _hapticService.setHapticEnabled(enabled);

    final settings = _currentUser?.settings;
    if (settings != null) {
      await updateSettings(settings.copyWith(hapticEnabled: enabled));
    } else {
      notifyListeners();
    }
  }

  /// Initialize user from Firebase Auth
  Future<void> initializeUser(User? firebaseUser) async {
    if (firebaseUser == null) {
      _currentUser = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      // Try to get existing user
      var user = await _userService.getUser(firebaseUser.uid);

      // Create new user if doesn't exist
      if (user == null) {
        final now = DateTime.now();
        user = UserModel(
          id: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          settings: UserSettings(soundEnabled: true, hapticEnabled: true),
          stats: UserStats(
            diceRolledToday: 0,
            gamesTimedToday: 0,
            scoresTrackedWeek: 0,
          ),
          createdAt: now,
          updatedAt: now,
        );
        await _userService.saveUser(user);
      }

      _currentUser = user;

      // Sync global flags from stored settings.
      _soundEffectsEnabled = user.settings.soundEnabled;
      _hapticEnabled = user.settings.hapticEnabled;
      _updateServiceSettings();
    } catch (e) {
      debugPrint('Error initializing user: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update user settings
  Future<void> updateSettings(UserSettings settings) async {
    if (_currentUser == null) return;

    try {
      await _userService.updateSettings(_currentUser!.id, settings);
      _currentUser = _currentUser!.copyWith(
        settings: settings,
        updatedAt: DateTime.now(),
      );

      _soundEffectsEnabled = settings.soundEnabled;
      _hapticEnabled = settings.hapticEnabled;
      _updateServiceSettings();
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating settings: $e');
    }
  }

  /// Update user stats
  Future<void> updateStats(UserStats stats) async {
    if (_currentUser == null) return;

    try {
      await _userService.updateStats(_currentUser!.id, stats);
      _currentUser = _currentUser!.copyWith(
        stats: stats,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating stats: $e');
    }
  }

  /// Increment dice rolled count
  Future<void> incrementDiceRolled() async {
    if (_currentUser == null) return;
    final newStats = _currentUser!.stats.copyWith(
      diceRolledToday: _currentUser!.stats.diceRolledToday + 1,
    );
    await updateStats(newStats);
  }

  /// Increment games timed count
  Future<void> incrementGamesTimed() async {
    if (_currentUser == null) return;
    final newStats = _currentUser!.stats.copyWith(
      gamesTimedToday: _currentUser!.stats.gamesTimedToday + 1,
    );
    await updateStats(newStats);
  }

  /// Increment scores tracked count
  Future<void> incrementScoresTracked() async {
    if (_currentUser == null) return;
    final newStats = _currentUser!.stats.copyWith(
      scoresTrackedWeek: _currentUser!.stats.scoresTrackedWeek + 1,
    );
    await updateStats(newStats);
  }

  /// Update audio and haptic services based on global settings.
  void _updateServiceSettings() {
    _audioService.setSoundEnabled(_soundEffectsEnabled);
    _hapticService.setHapticEnabled(_hapticEnabled);
  }

  /// Sign out
  Future<void> signOut() async {
    await _userService.clearLocalUser();
    _currentUser = null;
    notifyListeners();
  }
}
