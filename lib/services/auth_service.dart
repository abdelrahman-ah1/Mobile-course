import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../data/app_database.dart';
import '../models/app_user.dart';

/// Thrown when sign in or sign up fails. [message] is safe to show the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Handles accounts and the signed-in session.
///
/// Accounts live in the `users` table of the local database. Passwords are
/// never saved as plain text: each account keeps a random salt and the
/// SHA-256 hash of salt + password.
///
/// The id of the signed-in user is kept in [SharedPreferences] so the user
/// stays signed in after the app is closed.
class AuthService extends ChangeNotifier {
  AuthService(this._db, this._prefs);

  static const _sessionKey = 'auth.session_user_id';

  final AppDatabase _db;
  final SharedPreferences _prefs;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  /// Signs the user from the previous session back in, if there is one.
  /// Call once when the app starts.
  Future<void> restoreSession() async {
    final userId = _prefs.getInt(_sessionKey);
    if (userId == null) return;

    final user = await _db.findUserById(userId);
    if (user == null) {
      await _prefs.remove(_sessionKey);
      return;
    }
    _currentUser = user;
    notifyListeners();
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final salt = _generateSalt();
    final AppUser user;
    try {
      user = await _db.insertUser(
        name: name.trim(),
        email: _normalize(email),
        passwordHash: _hash(password, salt),
        salt: salt,
        createdAt: DateTime.now(),
      );
    } on DatabaseException catch (e) {
      // The users table has a UNIQUE constraint on email.
      if (e.isUniqueConstraintError()) {
        throw const AuthException('An account with this email already exists.');
      }
      rethrow;
    }
    await _startSession(user);
  }

  Future<void> signIn({required String email, required String password}) async {
    final account = await _db.findAccountByEmail(_normalize(email));
    final isValid =
        account != null &&
        account.passwordHash == _hash(password, account.salt);
    if (!isValid) {
      // Same message for unknown email and wrong password, so the form does
      // not reveal which emails have accounts.
      throw const AuthException('Incorrect email or password.');
    }
    await _startSession(account.user);
  }

  Future<void> signOut() async {
    await _prefs.remove(_sessionKey);
    _currentUser = null;
    notifyListeners();
  }

  Future<void> _startSession(AppUser user) async {
    await _prefs.setInt(_sessionKey, user.id);
    _currentUser = user;
    notifyListeners();
  }

  static String _normalize(String email) => email.trim().toLowerCase();

  static String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  static String _hash(String password, String salt) {
    return sha256.convert(utf8.encode('$salt$password')).toString();
  }
}
