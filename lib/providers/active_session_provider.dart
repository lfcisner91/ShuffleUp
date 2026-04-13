import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shuffleup/models/active_session_model.dart';
import 'package:shuffleup/services/audio_service.dart';
import 'package:shuffleup/services/user_stats_service.dart';

/// Provider for managing global active session state across all tools.
/// 
/// This provider tracks which tools are currently active (Timer, Dice, Score, Cards)
/// and maintains their live state so users can see ongoing sessions even when
/// navigating to other screens.
enum ActiveSessionEventType { timerCompleted }

class ActiveSessionEvent {
  final ActiveSessionEventType type;

  const ActiveSessionEvent._(this.type);

  const ActiveSessionEvent.timerCompleted() : this._(ActiveSessionEventType.timerCompleted);
}

class ActiveSessionProvider extends ChangeNotifier {
  ActiveSessionModel _session = const ActiveSessionModel();
  Timer? _timerCountdown;
  final AudioService _audioService = AudioService();
  final StreamController<ActiveSessionEvent> _events = StreamController<ActiveSessionEvent>.broadcast();

  /// Current session state
  ActiveSessionModel get session => _session;

  /// Broadcasts one-off session events (e.g., timer completed) for app-level UI listeners.
  Stream<ActiveSessionEvent> get events => _events.stream;

  // ============================================
  // COMPUTED PROPERTIES
  // ============================================

  /// Returns the total count of active tools (all 4 tools)
  int get totalActiveToolsCount {
    int count = 0;
    if (_session.timerIsActive) count++;
    if (_session.diceIsActive) count++;
    if (_session.scoreIsActive) count++;
    if (_session.cardsIsActive) count++;
    return count;
  }

  /// Returns the count of active tools excluding a specific tool type.
  /// Use this to show "X other tools active" in the header badge.
  int activeToolsCountExcluding(ToolType excludedTool) {
    int count = 0;
    if (excludedTool != ToolType.timer && _session.timerIsActive) count++;
    if (excludedTool != ToolType.dice && _session.diceIsActive) count++;
    if (excludedTool != ToolType.score && _session.scoreIsActive) count++;
    if (excludedTool != ToolType.cards && _session.cardsIsActive) count++;
    return count;
  }

  /// Checks if a specific tool is active
  bool isToolActive(ToolType tool) {
    switch (tool) {
      case ToolType.timer:
        return _session.timerIsActive;
      case ToolType.dice:
        return _session.diceIsActive;
      case ToolType.score:
        return _session.scoreIsActive;
      case ToolType.cards:
        return _session.cardsIsActive;
    }
  }

  /// Returns a list of all currently active tool types
  List<ToolType> get activeTools {
    final tools = <ToolType>[];
    if (_session.timerIsActive) tools.add(ToolType.timer);
    if (_session.diceIsActive) tools.add(ToolType.dice);
    if (_session.scoreIsActive) tools.add(ToolType.score);
    if (_session.cardsIsActive) tools.add(ToolType.cards);
    return tools;
  }

  // ============================================
  // TIMER TOOL METHODS
  // ============================================

  /// Activates the timer tool when user taps Start for the first time
  void activateTimer({required int initialSeconds}) {
    debugPrint('⏱️ ActiveSessionProvider.activateTimer: initialSeconds=$initialSeconds');
    _session = _session.copyWith(
      timerIsActive: true,
      timerRemainingSeconds: initialSeconds,
      timerIsRunning: true,
      timerHasCompleted: false,
    );
    _startTimerCountdown();
    notifyListeners();
  }

  /// Updates timer remaining seconds (called by the timer screen)
  void updateTimerSeconds(int seconds) {
    _session = _session.copyWith(timerRemainingSeconds: seconds);
    notifyListeners();
  }

  /// Adds seconds to the timer (for +30s, +1m, +2m, +5m quick time chips)
  void addTimerSeconds(int seconds) {
    final newSeconds = _session.timerRemainingSeconds + seconds;
    _session = _session.copyWith(
      timerRemainingSeconds: newSeconds,
      timerHasCompleted: newSeconds > 0 ? false : _session.timerHasCompleted,
    );
    notifyListeners();
  }

  /// Sets whether the timer is currently running (playing) or paused
  void setTimerRunning(bool isRunning) {
    _session = _session.copyWith(
      timerIsRunning: isRunning,
      timerHasCompleted: isRunning ? false : _session.timerHasCompleted,
    );
    if (isRunning) {
      _startTimerCountdown();
    } else {
      _stopTimerCountdown();
    }
    notifyListeners();
  }

  /// Ends the timer session (Reset button)
  void endTimerSession() {
    _stopTimerCountdown();
    _session = _session.copyWith(
      timerIsActive: false,
      timerRemainingSeconds: 0,
      timerIsRunning: false,
      timerHasCompleted: false,
      timerCompletionClaimed: false,
    );
    notifyListeners();
  }

  /// Called by TimerFullScreen when it handles the timer completion.
  /// This prevents the global banner from also showing.
  void claimTimerCompletion() {
    if (_session.timerCompletionClaimed) return;
    debugPrint('🏷️ ActiveSessionProvider.claimTimerCompletion: claimed by TimerFullScreen');
    _session = _session.copyWith(timerCompletionClaimed: true);
    notifyListeners();
  }

  void _startTimerCountdown() {
    _stopTimerCountdown();
    _timerCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_session.timerRemainingSeconds > 0 && _session.timerIsRunning) {
        _session = _session.copyWith(
          timerRemainingSeconds: _session.timerRemainingSeconds - 1,
        );
        notifyListeners();
      } else if (_session.timerRemainingSeconds <= 0) {
        _handleTimerCompleted();
      }
    });
  }

  void _stopTimerCountdown() {
    _timerCountdown?.cancel();
    _timerCountdown = null;
  }

  Future<void> _handleTimerCompleted() async {
    _stopTimerCountdown();

    // Ensure we only fire once.
    if (_session.timerHasCompleted) return;

    _session = _session.copyWith(
      timerRemainingSeconds: 0,
      timerIsRunning: false,
      timerHasCompleted: true,
      timerCompletionClaimed: false, // Reset claimed flag for new completion
    );
    notifyListeners();

    // Fire global side-effects.
    // Sound: respects any mute/sound setting wired into AudioService.
    await _audioService.playTimerAlarm();

    // UI (banner) is handled by an app-level listener.
    _events.add(const ActiveSessionEvent.timerCompleted());
  }

  // ============================================
  // DICE TOOL METHODS
  // ============================================

  /// Activates the dice tool when user taps Roll Dice for the first time
  void activateDice({required String result}) {
    debugPrint('🎲 ActiveSessionProvider.activateDice: result="$result"');
    _session = _session.copyWith(
      diceIsActive: true,
      diceLastResult: result,
    );
    notifyListeners();
  }

  /// Persists the currently selected dice type in global state.
  ///
  /// This is updated immediately when the user changes the dice type selector.
  void setDiceSelectedType(String diceType) {
    if (diceType.isEmpty) return;
    if (_session.diceSelectedType == diceType) return;
    debugPrint('🎲 ActiveSessionProvider.setDiceSelectedType: $diceType');
    _session = _session.copyWith(diceSelectedType: diceType);
    notifyListeners();
  }

  /// Persists the currently selected dice quantity in global state.
  ///
  /// This is updated immediately when the user increments/decrements quantity.
  void setDiceSelectedQuantity(int quantity) {
    final next = quantity.clamp(1, 10);
    if (_session.diceSelectedQuantity == next) return;
    debugPrint('🎲 ActiveSessionProvider.setDiceSelectedQuantity: $next');
    _session = _session.copyWith(diceSelectedQuantity: next);
    notifyListeners();
  }

  /// Updates the dice last result.
  ///
  /// Note: we also force `diceIsActive = true` to make this resilient in case
  /// the session state was reset/recreated while the user is still rolling.
  void updateDiceResult(String result) {
    debugPrint('🎲 ActiveSessionProvider.updateDiceResult: result="$result"');
    _session = _session.copyWith(
      diceIsActive: true,
      diceLastResult: result,
    );
    notifyListeners();
  }

  /// Ends the dice session
  void endDiceSession() {
    debugPrint('🎲 ActiveSessionProvider.endDiceSession');
    _session = _session.copyWith(
      diceIsActive: false,
      diceLastResult: '',
      diceSelectedType: 'D6',
      diceSelectedQuantity: 1,
    );
    notifyListeners();
  }

  // ============================================
  // SCORE TOOL METHODS
  // ============================================

  /// Gets the current score players
  List<ScorePlayerData> get scorePlayers => _session.scorePlayers;

  /// Gets the current target score
  int? get scoreTargetScore => _session.scoreTargetScore;

  /// Gets the current score activity log
  List<ScoreActivityData> get scoreActivity => _session.scoreActivity;

  /// Adds a player and activates the score session.
  ///
  /// We treat the score "game" as started when the first player is added to an
  /// empty session (this is the entry-point used by ScoreFullScreen/ScoreToolContent).
  void addScorePlayer(String name) {
    final wasEmpty = _session.scorePlayers.isEmpty;
    final newPlayers = List<ScorePlayerData>.from(_session.scorePlayers)..add(ScorePlayerData(name: name, score: 0));
    _session = _session.copyWith(scoreIsActive: true, scorePlayers: newPlayers);
    debugPrint('🎯 ActiveSessionProvider.addScorePlayer: name=$name, total=${newPlayers.length}');
    notifyListeners();

    if (wasEmpty) {
      try {
        UserStatsService().addScoreGameStarted(newPlayers.length);
      } catch (e) {
        debugPrint('Failed to log scoreGameStarted: $e');
      }
    }
  }

  /// Updates a player's name
  void updateScorePlayerName(int index, String newName) {
    if (index < 0 || index >= _session.scorePlayers.length) return;
    final newPlayers = List<ScorePlayerData>.from(_session.scorePlayers);
    newPlayers[index] = newPlayers[index].copyWith(name: newName);
    _session = _session.copyWith(scorePlayers: newPlayers);
    notifyListeners();
  }

  /// Updates a player's score and adds activity entry
  void updateScorePlayerScore(int index, int delta) {
    if (index < 0 || index >= _session.scorePlayers.length) return;
    final player = _session.scorePlayers[index];
    final newScore = (player.score + delta).clamp(0, 9999);
    
    final newPlayers = List<ScorePlayerData>.from(_session.scorePlayers);
    newPlayers[index] = newPlayers[index].copyWith(score: newScore);
    
    final newActivity = List<ScoreActivityData>.from(_session.scoreActivity)
      ..insert(0, ScoreActivityData(
        playerName: player.name,
        delta: delta,
        timestamp: DateTime.now(),
      ));
    
    _session = _session.copyWith(
      scorePlayers: newPlayers,
      scoreActivity: newActivity,
    );
    notifyListeners();
  }

  /// Deletes a player
  void deleteScorePlayer(int index) {
    if (index < 0 || index >= _session.scorePlayers.length) return;
    final player = _session.scorePlayers[index];
    
    final newPlayers = List<ScorePlayerData>.from(_session.scorePlayers)
      ..removeAt(index);
    
    final newActivity = List<ScoreActivityData>.from(_session.scoreActivity)
      ..insert(0, ScoreActivityData(
        playerName: player.name,
        delta: 0,
        timestamp: DateTime.now(),
        action: ScoreActivityAction.deletedPlayer,
      ));
    
    _session = _session.copyWith(
      scorePlayers: newPlayers,
      scoreActivity: newActivity,
    );
    debugPrint('🎯 ActiveSessionProvider.deleteScorePlayer: ${player.name}, remaining=${newPlayers.length}');
    notifyListeners();
  }

  /// Sets the target score
  void setScoreTargetScore(int? target) {
    _session = _session.copyWith(
      scoreTargetScore: target,
      clearScoreTargetScore: target == null,
    );
    notifyListeners();
  }

  /// Resets all player scores to zero
  void resetAllScores() {
    if (_session.scorePlayers.isEmpty) return;
    
    final newPlayers = _session.scorePlayers.map((p) => p.copyWith(score: 0)).toList();
    final newActivity = List<ScoreActivityData>.from(_session.scoreActivity)
      ..insert(0, ScoreActivityData(
        playerName: 'All players',
        delta: 0,
        timestamp: DateTime.now(),
        action: ScoreActivityAction.resetAll,
      ));
    
    _session = _session.copyWith(
      scorePlayers: newPlayers,
      scoreActivity: newActivity,
    );
    notifyListeners();
  }

  /// Activates the score tool when user adds the first player
  void activateScore() {
    _session = _session.copyWith(scoreIsActive: true);
    notifyListeners();
  }

  /// Ends the score session (New Game button) - clears all data
  void endScoreSession() {
    _session = _session.copyWith(
      scoreIsActive: false,
      scorePlayers: [],
      scoreActivity: [],
      clearScoreTargetScore: true,
    );
    debugPrint('🎯 ActiveSessionProvider.endScoreSession: cleared all data');
    notifyListeners();
  }

  // ============================================
  // CARDS TOOL METHODS
  // ============================================

  /// Activates the cards tool when user selects a deck
  void activateCards({required String deckName, required int cardCount}) {
    debugPrint('🃏 ActiveSessionProvider.activateCards: deck="$deckName", count=$cardCount');
    _session = _session.copyWith(
      cardsIsActive: true,
      cardsCurrentDeckName: deckName,
      cardsRemainingCount: cardCount,
    );
    notifyListeners();

    // Fire-and-forget stats logging (no UI dependency).
    try {
      UserStatsService().addCardsGameStarted(deckName);
    } catch (e) {
      debugPrint('Failed to log cardsGameStarted: $e');
    }
  }

  /// Updates the remaining cards count
  void updateCardsRemaining(int count) {
    debugPrint('🃏 ActiveSessionProvider.updateCardsRemaining: $count');
    _session = _session.copyWith(cardsRemainingCount: count);
    notifyListeners();
  }

  /// Updates the current card being shown
  void updateCurrentCard(String card) {
    _session = _session.copyWith(cardsCurrentCard: card);
    notifyListeners();
  }

  /// Ends the cards session (Reset button)
  void endCardsSession() {
    _session = _session.copyWith(
      cardsIsActive: false,
      cardsRemainingCount: 0,
      cardsCurrentDeckName: '',
      cardsCurrentCard: '',
    );
    notifyListeners();
  }

  // ============================================
  // GLOBAL METHODS
  // ============================================

  /// Ends all active sessions
  void endAllSessions() {
    _stopTimerCountdown();
    _session = const ActiveSessionModel();
    notifyListeners();
  }

  @override
  void dispose() {
    _stopTimerCountdown();
    _events.close();
    super.dispose();
  }
}
