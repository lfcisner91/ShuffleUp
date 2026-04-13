import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shuffleup/models/game_model.dart';

/// Game service for managing score tracking
class GameService {
  static final GameService _instance = GameService._internal();
  factory GameService() => _instance;
  GameService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a new game
  Future<GameModel> createGame({
    required String userId,
    required List<PlayerScore> players,
    int? targetScore,
  }) async {
    try {
      final now = DateTime.now();
      final gameRef = _firestore.collection('games').doc();
      
      final game = GameModel(
        id: gameRef.id,
        userId: userId,
        players: players,
        targetScore: targetScore,
        createdAt: now,
        updatedAt: now,
      );

      await gameRef.set(game.toJson()..remove('id'));
      return game;
    } catch (e) {
      debugPrint('Error creating game: $e');
      rethrow;
    }
  }

  /// Update player score
  Future<void> updatePlayerScore({
    required String gameId,
    required int playerIndex,
    required int newScore,
  }) async {
    try {
      final gameDoc = await _firestore.collection('games').doc(gameId).get();
      if (!gameDoc.exists) throw Exception('Game not found');

      final game = GameModel.fromJson({...gameDoc.data()!, 'id': gameDoc.id});
      final updatedPlayers = List<PlayerScore>.from(game.players);
      
      if (playerIndex >= 0 && playerIndex < updatedPlayers.length) {
        updatedPlayers[playerIndex] = updatedPlayers[playerIndex].copyWith(score: newScore);
        
        await _firestore.collection('games').doc(gameId).update({
          'players': updatedPlayers.map((e) => e.toJson()).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error updating player score: $e');
      rethrow;
    }
  }

  /// Get games for a user
  Future<List<GameModel>> getUserGames(String userId, {int limit = 10}) async {
    try {
      final snapshot = await _firestore
          .collection('games')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => GameModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      debugPrint('Error getting user games: $e');
      return [];
    }
  }

  /// Delete a game
  Future<void> deleteGame(String gameId) async {
    try {
      await _firestore.collection('games').doc(gameId).delete();
    } catch (e) {
      debugPrint('Error deleting game: $e');
      rethrow;
    }
  }
}
