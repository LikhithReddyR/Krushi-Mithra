import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  static const String _keyIsLoggedIn = 'auth_is_logged_in';
  static const String _keyUserEmail = 'auth_user_email';
  static const String _keyUserId = 'auth_user_id';
  static const String _keyUserName = 'auth_user_name';

  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  /// Reactive notifier for the active user display name (updates Home screen and other screens instantly)
  static final ValueNotifier<String> userNameNotifier = ValueNotifier<String>('Farmer');
  static String _cachedUid = '';

  /// Check if user is logged in via SharedPreferences session or Firebase Auth
  static Future<bool> isLoggedIn() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) return true;

    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  /// Get current user email
  static Future<String?> getUserEmail() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null && user.email!.isNotEmpty) {
      return user.email;
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserEmail);
  }

  /// Get current user ID (UID) - prioritizes verified persistent account UID
  static Future<String?> getUserId() async {
    if (_cachedUid.isNotEmpty) return _cachedUid;

    try {
      final prefs = await SharedPreferences.getInstance();
      final localUid = prefs.getString(_keyUserId);
      if (localUid != null && localUid.isNotEmpty) {
        _cachedUid = localUid;
        return localUid;
      }
    } catch (_) {}

    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      _cachedUid = user.uid;
      return user.uid;
    }
    return null;
  }

  /// Get current user display name and synchronize with userNameNotifier
  static Future<String?> getUserName() async {
    // 1. Check current notifier if already populated
    if (userNameNotifier.value.isNotEmpty && userNameNotifier.value != 'Farmer') {
      return userNameNotifier.value;
    }
    // 2. Check SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      final localName = prefs.getString(_keyUserName);
      if (localName != null && localName.trim().isNotEmpty) {
        final val = localName.trim();
        userNameNotifier.value = val;
        return val;
      }
    } catch (_) {}
    // 3. Check Firebase Auth user display name
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && user.displayName != null && user.displayName!.trim().isNotEmpty) {
        final val = user.displayName!.trim();
        userNameNotifier.value = val;
        return val;
      }
    } catch (_) {}
    return null;
  }

  /// Update user name across notifier, SharedPreferences, and Firebase Auth
  static Future<void> updateUserName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    userNameNotifier.value = trimmed;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyUserName, trimmed);
    } catch (e) {
      debugPrint('Error updating user name in prefs: $e');
    }

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.updateDisplayName(trimmed);
      }
    } catch (_) {}
  }

  /// Synchronous fallback UID
  static String get currentUserIdSync {
    if (_cachedUid.isNotEmpty) return _cachedUid;
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  /// Save session on successful login via OTP
  static Future<void> saveSession({
    required String email,
    required String uid,
    String? name,
  }) async {
    try {
      _cachedUid = uid;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, true);
      await prefs.setString(_keyUserEmail, email.trim());
      await prefs.setString(_keyUserId, uid);
      if (name != null && name.trim().isNotEmpty) {
        final trimmed = name.trim();
        await prefs.setString(_keyUserName, trimmed);
        userNameNotifier.value = trimmed;
      }
    } catch (e) {
      debugPrint('Error saving auth session to SharedPreferences: $e');
    }
  }

  /// Ensure Firebase Auth has an active session for this user
  static Future<User?> ensureFirebaseAuthUser({required String email}) async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) return user;

      final userCredential = await FirebaseAuth.instance.signInAnonymously();
      return userCredential.user;
    } catch (e) {
      debugPrint('Note: FirebaseAuth signInAnonymously: $e');
      return FirebaseAuth.instance.currentUser;
    }
  }

  /// Clear in-memory cached UID and reset display name
  static void clearMemoryCache() {
    _cachedUid = '';
    userNameNotifier.value = 'Farmer';
  }

  /// Fully log out user from both Firebase Auth and local storage
  static Future<void> logout() async {
    clearMemoryCache();
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('Error during FirebaseAuth signOut: $e');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyIsLoggedIn);
      await prefs.remove(_keyUserEmail);
      await prefs.remove(_keyUserId);
      await prefs.remove(_keyUserName);
    } catch (e) {
      debugPrint('Error clearing SharedPreferences auth session: $e');
    }
  }
}
