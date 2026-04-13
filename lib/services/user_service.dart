import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:shuffleup/models/user_model.dart';

/// User service for managing user data
class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _localKey = 'current_user';

  /// Get user by ID from Firestore
  Future<UserModel?> getUser(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists) return null;
      return UserModel.fromJson({...doc.data()!, 'id': doc.id});
    } catch (e) {
      debugPrint('Error getting user: $e');
      return null;
    }
  }

  /// Create or update user in Firestore
  Future<void> saveUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).set(
        user.toJson()..remove('id'),
        SetOptions(merge: true),
      );
      await _saveLocalUser(user);
    } catch (e) {
      debugPrint('Error saving user: $e');
      rethrow;
    }
  }

  /// Update user settings
  Future<void> updateSettings(String userId, UserSettings settings) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'settings': settings.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating settings: $e');
      rethrow;
    }
  }

  /// Update user stats
  Future<void> updateStats(String userId, UserStats stats) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'stats': stats.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating stats: $e');
      rethrow;
    }
  }

  /// Save user locally
  Future<void> _saveLocalUser(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localKey, jsonEncode(user.toJson()));
    } catch (e) {
      debugPrint('Error saving user locally: $e');
    }
  }

  /// Get local user
  Future<UserModel?> getLocalUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_localKey);
      if (data == null) return null;
      return UserModel.fromJson(jsonDecode(data) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error getting local user: $e');
      return null;
    }
  }

  /// Clear local user
  Future<void> clearLocalUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localKey);
    } catch (e) {
      debugPrint('Error clearing local user: $e');
    }
  }
}
