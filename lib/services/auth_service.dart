import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
/// Accounts are stored on the device with [SharedPreferences]. Passwords are
/// never saved as plain text: each account keeps a random salt and the
/// SHA-256 hash of salt + password.
class AuthService extends ChangeNotifier {
  AuthService(this._prefs) {
    _restoreSession();
  }

  static const _accountsKey = 'auth.accounts';
  static const _sessionKey = 'auth.session';

  final SharedPreferences _prefs;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalize(email);
    final accounts = _readAccounts();
    if (accounts.containsKey(normalizedEmail)) {
      throw const AuthException('An account with this email already exists.');
    }

    final user = AppUser(
      name: name.trim(),
      email: normalizedEmail,
      createdAt: DateTime.now(),
    );
    final salt = _generateSalt();
    accounts[normalizedEmail] = {
      ...user.toJson(),
      'salt': salt,
      'passwordHash': _hash(password, salt),
    };
    await _prefs.setString(_accountsKey, jsonEncode(accounts));
    await _startSession(user);
  }

  Future<void> signIn({required String email, required String password}) async {
    final account = _readAccounts()[_normalize(email)];
    final isValid =
        account != null &&
        account['passwordHash'] == _hash(password, account['salt'] as String);
    if (!isValid) {
      // Same message for unknown email and wrong password, so the form does
      // not reveal which emails have accounts.
      throw const AuthException('Incorrect email or password.');
    }
    await _startSession(AppUser.fromJson(account));
  }

  Future<void> signOut() async {
    await _prefs.remove(_sessionKey);
    _currentUser = null;
    notifyListeners();
  }

  void _restoreSession() {
    final email = _prefs.getString(_sessionKey);
    if (email == null) return;
    final account = _readAccounts()[email];
    if (account != null) _currentUser = AppUser.fromJson(account);
  }

  Future<void> _startSession(AppUser user) async {
    await _prefs.setString(_sessionKey, user.email);
    _currentUser = user;
    notifyListeners();
  }

  Map<String, Map<String, dynamic>> _readAccounts() {
    final raw = _prefs.getString(_accountsKey);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (email, account) => MapEntry(email, account as Map<String, dynamic>),
    );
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
