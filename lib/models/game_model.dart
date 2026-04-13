import 'package:cloud_firestore/cloud_firestore.dart';

/// Game model for score tracking
class GameModel {
  final String id;
  final String userId;
  final List<PlayerScore> players;
  final int? targetScore;
  final DateTime createdAt;
  final DateTime updatedAt;

  GameModel({
    required this.id,
    required this.userId,
    required this.players,
    this.targetScore,
    required this.createdAt,
    required this.updatedAt,
  });

  factory GameModel.fromJson(Map<String, dynamic> json) => GameModel(
    id: json['id'] as String,
    userId: json['userId'] as String,
    players: (json['players'] as List<dynamic>)
        .map((e) => PlayerScore.fromJson(e as Map<String, dynamic>))
        .toList(),
    targetScore: json['targetScore'] as int?,
    createdAt: (json['createdAt'] as Timestamp).toDate(),
    updatedAt: (json['updatedAt'] as Timestamp).toDate(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'players': players.map((e) => e.toJson()).toList(),
    'targetScore': targetScore,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  GameModel copyWith({
    String? id,
    String? userId,
    List<PlayerScore>? players,
    int? targetScore,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => GameModel(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    players: players ?? this.players,
    targetScore: targetScore ?? this.targetScore,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// Player score entry
class PlayerScore {
  final String name;
  final int score;

  PlayerScore({
    required this.name,
    required this.score,
  });

  factory PlayerScore.fromJson(Map<String, dynamic> json) => PlayerScore(
    name: json['name'] as String,
    score: json['score'] as int? ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'score': score,
  };

  PlayerScore copyWith({
    String? name,
    int? score,
  }) => PlayerScore(
    name: name ?? this.name,
    score: score ?? this.score,
  );
}
