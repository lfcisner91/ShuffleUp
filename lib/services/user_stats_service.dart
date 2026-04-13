import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Activity type for recent activity tracking
enum ActivityType {
  diceRoll,
  timer,
  scoreUpdate,
  scoreGameStarted,
  cardsShuffle,
  cardsGameStarted,
}

/// Recent activity item
class RecentActivity {
  final ActivityType type;
  final DateTime createdAt;
  final Map<String, dynamic> payload;

  RecentActivity({
    required this.type,
    required this.createdAt,
    required this.payload,
  });

  factory RecentActivity.fromJson(Map<String, dynamic> json) => RecentActivity(
    type: ActivityType.values.firstWhere(
      (e) => e.toString().split('.').last == json['type'],
      orElse: () => ActivityType.diceRoll,
    ),
    createdAt: (json['createdAt'] as Timestamp).toDate(),
    payload: Map<String, dynamic>.from(json['payload'] as Map? ?? {}),
  );

  Map<String, dynamic> toJson() => {
    'type': type.toString().split('.').last,
    'createdAt': Timestamp.fromDate(createdAt),
    'payload': payload,
  };

  String get displayText {
    switch (type) {
      case ActivityType.diceRoll:
        final qty = payload['diceCount'] ?? 1;
        final diceType = payload['diceType'];
        if (diceType is String && diceType.isNotEmpty) {
          return 'Rolled $qty× $diceType';
        }
        return 'Rolled $qty dice';
      case ActivityType.timer:
        return 'Started ${payload['minutes'] ?? 5}min timer';
      case ActivityType.scoreUpdate:
        return 'Tracked score for ${payload['playerCount'] ?? 2} players';
      case ActivityType.scoreGameStarted:
        return 'Started score game (${payload['playerCount'] ?? 2} players)';
      case ActivityType.cardsShuffle:
        return 'Shuffled ${payload['deckName'] ?? 'cards'}';
      case ActivityType.cardsGameStarted:
        return 'Started cards game (${payload['deckName'] ?? 'cards'})';
    }
  }

  String get icon {
    switch (type) {
      case ActivityType.diceRoll:
        return '🎲';
      case ActivityType.timer:
        return '⏱️';
      case ActivityType.scoreUpdate:
        return '🏆';
      case ActivityType.scoreGameStarted:
        return '🏁';
      case ActivityType.cardsShuffle:
        return '🃏';
      case ActivityType.cardsGameStarted:
        return '🃏';
    }
  }
}

/// User stats model for Firestore
class UserStatsModel {
  final int diceRolledToday;
  final int gamesTimedToday;
  final int scoresTrackedWeek;
  final DateTime lastUpdated;
  final List<RecentActivity> recentActivities;

  UserStatsModel({
    required this.diceRolledToday,
    required this.gamesTimedToday,
    required this.scoresTrackedWeek,
    required this.lastUpdated,
    required this.recentActivities,
  });

  factory UserStatsModel.empty() => UserStatsModel(
    diceRolledToday: 0,
    gamesTimedToday: 0,
    scoresTrackedWeek: 0,
    lastUpdated: DateTime.now(),
    recentActivities: [],
  );

  factory UserStatsModel.fromJson(Map<String, dynamic> json) {
    final activitiesList = json['recentActivities'] as List? ?? [];
    return UserStatsModel(
      diceRolledToday: json['diceRolledToday'] as int? ?? 0,
      gamesTimedToday: json['gamesTimedToday'] as int? ?? 0,
      scoresTrackedWeek: json['scoresTrackedWeek'] as int? ?? 0,
      lastUpdated: (json['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
      recentActivities: activitiesList.map((e) => RecentActivity.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'diceRolledToday': diceRolledToday,
    'gamesTimedToday': gamesTimedToday,
    'scoresTrackedWeek': scoresTrackedWeek,
    'lastUpdated': Timestamp.fromDate(lastUpdated),
    'recentActivities': recentActivities.map((e) => e.toJson()).toList(),
  };
}

/// User stats service for managing user_stats collection
class UserStatsService {
  static final UserStatsService _instance = UserStatsService._internal();
  factory UserStatsService() => _instance;
  UserStatsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _docIdFor(User? user) {
    final uid = user?.uid;
    return (uid == null || uid.isEmpty) ? 'current_user' : uid;
  }

  Future<String> _ensureDocId() async {
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      try {
        await FirebaseAuth.instance.signInAnonymously();
        user = FirebaseAuth.instance.currentUser;
      } catch (e) {
        debugPrint('Error signing in anonymously (stats): $e');
      }
    }
    return _docIdFor(user);
  }

  /// Get user stats
  Future<UserStatsModel> getStats() async {
    try {
      final docId = await _ensureDocId();
      final doc = await _firestore.collection('user_stats').doc(docId).get();
      if (!doc.exists) return UserStatsModel.empty();
      return UserStatsModel.fromJson(doc.data()!);
    } catch (e) {
      debugPrint('Error getting user stats: $e');
      return UserStatsModel.empty();
    }
  }

  /// Stream user stats
  Stream<UserStatsModel> streamStats() {
    // IMPORTANT:
    // We must *switch* the Firestore subscription when auth state changes.
    // `asyncExpand` is NOT a switch-map; it keeps the first inner stream alive
    // forever (Firestore snapshots never complete), which can leave the UI
    // stuck listening to `user_stats/current_user` even after anonymous sign-in.
    final controller = StreamController<UserStatsModel>.broadcast();

    StreamSubscription<User?>? authSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? docSub;

    void listenToDoc(String docId) {
      docSub?.cancel();
      debugPrint('UserStatsService.streamStats() listening to user_stats/$docId');
      docSub = _firestore.collection('user_stats').doc(docId).snapshots().listen(
        (doc) {
          if (!doc.exists || doc.data() == null) {
            controller.add(UserStatsModel.empty());
            return;
          }
          controller.add(UserStatsModel.fromJson(doc.data()!));
        },
        onError: (e) {
          debugPrint('UserStatsService.streamStats() snapshot error: $e');
          controller.add(UserStatsModel.empty());
        },
      );
    }

    authSub = FirebaseAuth.instance.authStateChanges().listen(
      (user) async {
        if (user == null) {
          final docId = await _ensureDocId();
          listenToDoc(docId);
          return;
        }
        listenToDoc(user.uid);
      },
      onError: (e) {
        debugPrint('UserStatsService.streamStats() auth error: $e');
        controller.add(UserStatsModel.empty());
      },
    );

    controller.onCancel = () {
      authSub?.cancel();
      docSub?.cancel();
    };

    return controller.stream;
  }

  /// Increment dice rolled today
  Future<void> incrementDiceRolled(int diceCount, {String? diceType}) async {
    try {
      final docId = await _ensureDocId();
      debugPrint('📊 Writing dice roll to user_stats/$docId (count: $diceCount, type: $diceType)');
      
      await _firestore.collection('user_stats').doc(docId).set({
        'diceRolledToday': FieldValue.increment(diceCount),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      debugPrint('✅ Dice roll stats written successfully');
      
      await _addRecentActivity(
        ActivityType.diceRoll,
        {
          'diceCount': diceCount,
          if (diceType != null) 'diceType': diceType,
        },
        docIdOverride: docId,
      );
      
      debugPrint('✅ Dice roll activity added successfully');
    } catch (e) {
      debugPrint('❌ Error incrementing dice rolled: $e');
    }
  }

  /// Increment games timed today
  Future<void> incrementGamesTimed(int minutes) async {
    try {
      final docId = await _ensureDocId();
      await _firestore.collection('user_stats').doc(docId).set({
        'gamesTimedToday': FieldValue.increment(1),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      await _addRecentActivity(
        ActivityType.timer,
        {'minutes': minutes},
        docIdOverride: docId,
      );
    } catch (e) {
      debugPrint('Error incrementing games timed: $e');
    }
  }

  /// Increment scores tracked this week
  Future<void> incrementScoresTracked(int playerCount) async {
    try {
      final docId = await _ensureDocId();
      await _firestore.collection('user_stats').doc(docId).set({
        'scoresTrackedWeek': FieldValue.increment(1),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      await _addRecentActivity(
        ActivityType.scoreUpdate,
        {'playerCount': playerCount},
        docIdOverride: docId,
      );
    } catch (e) {
      debugPrint('Error incrementing scores tracked: $e');
    }
  }

  /// Add cards shuffle activity
  Future<void> addCardsShuffle(String deckName) async {
    try {
      final docId = await _ensureDocId();
      await _addRecentActivity(
        ActivityType.cardsShuffle,
        {'deckName': deckName},
        docIdOverride: docId,
      );
    } catch (e) {
      debugPrint('Error adding cards shuffle activity: $e');
    }
  }

  /// Track that a cards "game/session" was started (deck selected).
  Future<void> addCardsGameStarted(String deckName) async {
    try {
      final docId = await _ensureDocId();
      await _addRecentActivity(
        ActivityType.cardsGameStarted,
        {'deckName': deckName},
        docIdOverride: docId,
      );
    } catch (e) {
      debugPrint('Error adding cards game started activity: $e');
    }
  }

  /// Track that a score game was started.
  Future<void> addScoreGameStarted(int playerCount) async {
    try {
      final docId = await _ensureDocId();
      await _addRecentActivity(
        ActivityType.scoreGameStarted,
        {'playerCount': playerCount},
        docIdOverride: docId,
      );
    } catch (e) {
      debugPrint('Error adding score game started activity: $e');
    }
  }

  /// Add recent activity
  Future<void> _addRecentActivity(ActivityType type, Map<String, dynamic> payload, {String? docIdOverride}) async {
    try {
      final docId = docIdOverride ?? await _ensureDocId();
      final activity = RecentActivity(
        type: type,
        createdAt: DateTime.now(),
        payload: payload,
      );
      
      debugPrint('📝 Reading existing activities from user_stats/$docId');
      final doc = await _firestore.collection('user_stats').doc(docId).get();
      final activities = <RecentActivity>[];
      
      if (doc.exists) {
        final data = doc.data()!;
        final activitiesList = data['recentActivities'] as List? ?? [];
        activities.addAll(
          activitiesList.map((e) => RecentActivity.fromJson(e as Map<String, dynamic>)),
        );
        debugPrint('📝 Found ${activities.length} existing activities');
      } else {
        debugPrint('📝 No existing activities found (new doc)');
      }
      
      activities.insert(0, activity);
      if (activities.length > 10) {
        activities.removeRange(10, activities.length);
      }
      
      debugPrint('📝 Writing ${activities.length} activities to Firestore');
      await _firestore.collection('user_stats').doc(docId).set({
        'recentActivities': activities.map((e) => e.toJson()).toList(),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      debugPrint('✅ Recent activities written successfully');
    } catch (e) {
      debugPrint('❌ Error adding recent activity: $e');
    }
  }

  /// Reset daily stats (call at midnight)
  Future<void> resetDailyStats() async {
    try {
      final docId = await _ensureDocId();
      await _firestore.collection('user_stats').doc(docId).set({
        'diceRolledToday': 0,
        'gamesTimedToday': 0,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error resetting daily stats: $e');
    }
  }
}
