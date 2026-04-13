import 'package:cloud_firestore/cloud_firestore.dart';

/// User model for ShuffleUp
class UserModel {
  final String id;
  final String email;
  final UserSettings settings;
  final UserStats stats;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.email,
    required this.settings,
    required this.stats,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] as String,
    email: json['email'] as String,
    settings: UserSettings.fromJson(json['settings'] as Map<String, dynamic>),
    stats: UserStats.fromJson(json['stats'] as Map<String, dynamic>),
    createdAt: (json['createdAt'] as Timestamp).toDate(),
    updatedAt: (json['updatedAt'] as Timestamp).toDate(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'settings': settings.toJson(),
    'stats': stats.toJson(),
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  UserModel copyWith({
    String? id,
    String? email,
    UserSettings? settings,
    UserStats? stats,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => UserModel(
    id: id ?? this.id,
    email: email ?? this.email,
    settings: settings ?? this.settings,
    stats: stats ?? this.stats,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// User settings model
class UserSettings {
  final bool soundEnabled;
  final bool hapticEnabled;

  UserSettings({
    required this.soundEnabled,
    required this.hapticEnabled,
  });

  factory UserSettings.fromJson(Map<String, dynamic> json) => UserSettings(
    soundEnabled: json['soundEnabled'] as bool? ?? true,
    hapticEnabled: json['hapticEnabled'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'soundEnabled': soundEnabled,
    'hapticEnabled': hapticEnabled,
  };

  UserSettings copyWith({
    bool? soundEnabled,
    bool? hapticEnabled,
  }) => UserSettings(
    soundEnabled: soundEnabled ?? this.soundEnabled,
    hapticEnabled: hapticEnabled ?? this.hapticEnabled,
  );
}

/// User statistics model
class UserStats {
  final int diceRolledToday;
  final int gamesTimedToday;
  final int scoresTrackedWeek;

  UserStats({
    required this.diceRolledToday,
    required this.gamesTimedToday,
    required this.scoresTrackedWeek,
  });

  factory UserStats.fromJson(Map<String, dynamic> json) => UserStats(
    diceRolledToday: json['diceRolledToday'] as int? ?? 0,
    gamesTimedToday: json['gamesTimedToday'] as int? ?? 0,
    scoresTrackedWeek: json['scoresTrackedWeek'] as int? ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'diceRolledToday': diceRolledToday,
    'gamesTimedToday': gamesTimedToday,
    'scoresTrackedWeek': scoresTrackedWeek,
  };

  UserStats copyWith({
    int? diceRolledToday,
    int? gamesTimedToday,
    int? scoresTrackedWeek,
  }) => UserStats(
    diceRolledToday: diceRolledToday ?? this.diceRolledToday,
    gamesTimedToday: gamesTimedToday ?? this.gamesTimedToday,
    scoresTrackedWeek: scoresTrackedWeek ?? this.scoresTrackedWeek,
  );
}
