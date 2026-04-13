/// Data model representing the global active session state for all tools.
///
/// Tracks which tools are currently active (in use) and their live state,
/// allowing users to see ongoing tool sessions even when navigating to other screens.
class ActiveSessionModel {
  // Timer tool state
  final bool timerIsActive;
  final int timerRemainingSeconds;
  final bool timerIsRunning;

  /// True when the timer has reached 0 (completion state).
  ///
  /// This is intentionally separate from [timerIsActive] so the timer can remain
  /// active (showing "Time's up!") even after it stops running.
  final bool timerHasCompleted;

  /// True when the TimerFullScreen has claimed the timer completion.
  /// When claimed, the global banner listener will NOT show the top banner.
  final bool timerCompletionClaimed;

  // Dice tool state
  final bool diceIsActive;
  final String diceLastResult;

  /// Stores the currently selected die type (e.g. "D4", "D6", "D20").
  ///
  /// Used to restore the Dice Roller UI when a dice session is active.
  final String diceSelectedType;

  /// Stores the currently selected quantity.
  ///
  /// Used to restore the Dice Roller UI when a dice session is active.
  final int diceSelectedQuantity;

  // Score tool state
  final bool scoreIsActive;
  final List<ScorePlayerData> scorePlayers;
  final int? scoreTargetScore;
  final List<ScoreActivityData> scoreActivity;

  // Cards tool state
  final bool cardsIsActive;
  final int cardsRemainingCount;
  final String cardsCurrentDeckName;
  final String cardsCurrentCard;

  const ActiveSessionModel({
    this.timerIsActive = false,
    this.timerRemainingSeconds = 0,
    this.timerIsRunning = false,
    this.timerHasCompleted = false,
    this.timerCompletionClaimed = false,
    this.diceIsActive = false,
    this.diceLastResult = '',
    this.diceSelectedType = 'D6',
    this.diceSelectedQuantity = 1,
    this.scoreIsActive = false,
    this.scorePlayers = const [],
    this.scoreTargetScore,
    this.scoreActivity = const [],
    this.cardsIsActive = false,
    this.cardsRemainingCount = 0,
    this.cardsCurrentDeckName = '',
    this.cardsCurrentCard = '',
  });

  /// Creates a copy with updated fields
  ActiveSessionModel copyWith({
    bool? timerIsActive,
    int? timerRemainingSeconds,
    bool? timerIsRunning,
    bool? timerHasCompleted,
    bool? timerCompletionClaimed,
    bool? diceIsActive,
    String? diceLastResult,
    String? diceSelectedType,
    int? diceSelectedQuantity,
    bool? scoreIsActive,
    List<ScorePlayerData>? scorePlayers,
    int? scoreTargetScore,
    bool clearScoreTargetScore = false,
    List<ScoreActivityData>? scoreActivity,
    bool? cardsIsActive,
    int? cardsRemainingCount,
    String? cardsCurrentDeckName,
    String? cardsCurrentCard,
  }) {
    return ActiveSessionModel(
      timerIsActive: timerIsActive ?? this.timerIsActive,
      timerRemainingSeconds: timerRemainingSeconds ?? this.timerRemainingSeconds,
      timerIsRunning: timerIsRunning ?? this.timerIsRunning,
      timerHasCompleted: timerHasCompleted ?? this.timerHasCompleted,
      timerCompletionClaimed: timerCompletionClaimed ?? this.timerCompletionClaimed,
      diceIsActive: diceIsActive ?? this.diceIsActive,
      diceLastResult: diceLastResult ?? this.diceLastResult,
      diceSelectedType: diceSelectedType ?? this.diceSelectedType,
      diceSelectedQuantity: diceSelectedQuantity ?? this.diceSelectedQuantity,
      scoreIsActive: scoreIsActive ?? this.scoreIsActive,
      scorePlayers: scorePlayers ?? this.scorePlayers,
      scoreTargetScore: clearScoreTargetScore ? null : (scoreTargetScore ?? this.scoreTargetScore),
      scoreActivity: scoreActivity ?? this.scoreActivity,
      cardsIsActive: cardsIsActive ?? this.cardsIsActive,
      cardsRemainingCount: cardsRemainingCount ?? this.cardsRemainingCount,
      cardsCurrentDeckName: cardsCurrentDeckName ?? this.cardsCurrentDeckName,
      cardsCurrentCard: cardsCurrentCard ?? this.cardsCurrentCard,
    );
  }

  /// Converts the model to a JSON map
  Map<String, dynamic> toJson() => {
    'timerIsActive': timerIsActive,
    'timerRemainingSeconds': timerRemainingSeconds,
    'timerIsRunning': timerIsRunning,
    'timerHasCompleted': timerHasCompleted,
    'timerCompletionClaimed': timerCompletionClaimed,
    'diceIsActive': diceIsActive,
    'diceLastResult': diceLastResult,
    'diceSelectedType': diceSelectedType,
    'diceSelectedQuantity': diceSelectedQuantity,
    'scoreIsActive': scoreIsActive,
    'scorePlayers': scorePlayers.map((p) => p.toJson()).toList(),
    'scoreTargetScore': scoreTargetScore,
    'scoreActivity': scoreActivity.map((a) => a.toJson()).toList(),
    'cardsIsActive': cardsIsActive,
    'cardsRemainingCount': cardsRemainingCount,
    'cardsCurrentDeckName': cardsCurrentDeckName,
    'cardsCurrentCard': cardsCurrentCard,
  };

  /// Creates a model from a JSON map
  factory ActiveSessionModel.fromJson(Map<String, dynamic> json) {
    return ActiveSessionModel(
      timerIsActive: json['timerIsActive'] as bool? ?? false,
      timerRemainingSeconds: json['timerRemainingSeconds'] as int? ?? 0,
      timerIsRunning: json['timerIsRunning'] as bool? ?? false,
      timerHasCompleted: json['timerHasCompleted'] as bool? ?? false,
      timerCompletionClaimed: json['timerCompletionClaimed'] as bool? ?? false,
      diceIsActive: json['diceIsActive'] as bool? ?? false,
      diceLastResult: json['diceLastResult'] as String? ?? '',
      diceSelectedType: json['diceSelectedType'] as String? ?? 'D6',
      diceSelectedQuantity: json['diceSelectedQuantity'] as int? ?? 1,
      scoreIsActive: json['scoreIsActive'] as bool? ?? false,
      scorePlayers: (json['scorePlayers'] as List<dynamic>?)
          ?.map((p) => ScorePlayerData.fromJson(p as Map<String, dynamic>))
          .toList() ?? [],
      scoreTargetScore: json['scoreTargetScore'] as int?,
      scoreActivity: (json['scoreActivity'] as List<dynamic>?)
          ?.map((a) => ScoreActivityData.fromJson(a as Map<String, dynamic>))
          .toList() ?? [],
      cardsIsActive: json['cardsIsActive'] as bool? ?? false,
      cardsRemainingCount: json['cardsRemainingCount'] as int? ?? 0,
      cardsCurrentDeckName: json['cardsCurrentDeckName'] as String? ?? '',
      cardsCurrentCard: json['cardsCurrentCard'] as String? ?? '',
    );
  }

  @override
  String toString() => 'ActiveSessionModel('
      'timerIsActive: $timerIsActive, '
      'timerRemainingSeconds: $timerRemainingSeconds, '
      'timerIsRunning: $timerIsRunning, '
      'timerHasCompleted: $timerHasCompleted, '
      'timerCompletionClaimed: $timerCompletionClaimed, '
      'diceIsActive: $diceIsActive, '
      'diceLastResult: $diceLastResult, '
      'diceSelectedType: $diceSelectedType, '
      'diceSelectedQuantity: $diceSelectedQuantity, '
      'scoreIsActive: $scoreIsActive, '
      'scorePlayers: $scorePlayers, '
      'scoreTargetScore: $scoreTargetScore, '
      'cardsIsActive: $cardsIsActive, '
      'cardsRemainingCount: $cardsRemainingCount, '
      'cardsCurrentDeckName: $cardsCurrentDeckName, '
      'cardsCurrentCard: $cardsCurrentCard)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ActiveSessionModel &&
          runtimeType == other.runtimeType &&
          timerIsActive == other.timerIsActive &&
          timerRemainingSeconds == other.timerRemainingSeconds &&
          timerIsRunning == other.timerIsRunning &&
          timerHasCompleted == other.timerHasCompleted &&
          timerCompletionClaimed == other.timerCompletionClaimed &&
          diceIsActive == other.diceIsActive &&
          diceLastResult == other.diceLastResult &&
          diceSelectedType == other.diceSelectedType &&
          diceSelectedQuantity == other.diceSelectedQuantity &&
          scoreIsActive == other.scoreIsActive &&
          _listEquals(scorePlayers, other.scorePlayers) &&
          scoreTargetScore == other.scoreTargetScore &&
          cardsIsActive == other.cardsIsActive &&
          cardsRemainingCount == other.cardsRemainingCount &&
          cardsCurrentDeckName == other.cardsCurrentDeckName &&
          cardsCurrentCard == other.cardsCurrentCard;

  @override
  int get hashCode =>
      timerIsActive.hashCode ^
      timerRemainingSeconds.hashCode ^
      timerIsRunning.hashCode ^
      timerHasCompleted.hashCode ^
      timerCompletionClaimed.hashCode ^
      diceIsActive.hashCode ^
      diceLastResult.hashCode ^
      diceSelectedType.hashCode ^
      diceSelectedQuantity.hashCode ^
      scoreIsActive.hashCode ^
      scorePlayers.hashCode ^
      scoreTargetScore.hashCode ^
      cardsIsActive.hashCode ^
      cardsRemainingCount.hashCode ^
      cardsCurrentDeckName.hashCode ^
      cardsCurrentCard.hashCode;
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Player data for score tracking in active session
class ScorePlayerData {
  final String name;
  final int score;

  const ScorePlayerData({required this.name, required this.score});

  Map<String, dynamic> toJson() => {'name': name, 'score': score};

  factory ScorePlayerData.fromJson(Map<String, dynamic> json) => ScorePlayerData(
    name: json['name'] as String? ?? '',
    score: json['score'] as int? ?? 0,
  );

  ScorePlayerData copyWith({String? name, int? score}) => ScorePlayerData(
    name: name ?? this.name,
    score: score ?? this.score,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScorePlayerData && name == other.name && score == other.score;

  @override
  int get hashCode => name.hashCode ^ score.hashCode;
}

/// Activity log entry for score tracking
enum ScoreActivityAction { scoreChange, resetAll, deletedPlayer }

class ScoreActivityData {
  final String playerName;
  final int delta;
  final DateTime timestamp;
  final ScoreActivityAction action;

  const ScoreActivityData({
    required this.playerName,
    required this.delta,
    required this.timestamp,
    this.action = ScoreActivityAction.scoreChange,
  });

  Map<String, dynamic> toJson() => {
    'playerName': playerName,
    'delta': delta,
    'timestamp': timestamp.toIso8601String(),
    'action': action.name,
  };

  factory ScoreActivityData.fromJson(Map<String, dynamic> json) => ScoreActivityData(
    playerName: json['playerName'] as String? ?? '',
    delta: json['delta'] as int? ?? 0,
    timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
    action: ScoreActivityAction.values.firstWhere(
      (e) => e.name == json['action'],
      orElse: () => ScoreActivityAction.scoreChange,
    ),
  );
}

/// Enum representing the different tool types in the app
enum ToolType {
  timer,
  dice,
  score,
  cards,
}
