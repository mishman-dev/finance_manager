import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'database_service.dart';

class AuthService {
  static const String _sessionKey = 'session_user_id';
  final _db = DatabaseService.instance;

  // ─── Password Hashing ────────────────────────────────────────────────────────

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  String _hashPassword(String password, String salt) {
    final key = utf8.encode(password + salt);
    final hash = sha256.convert(key);
    return hash.toString();
  }

  // ─── Registration ────────────────────────────────────────────────────────────

  Future<AuthResult> register({
    required String username,
    required String email,
    required String password,
  }) async {
    // Validation
    if (username.trim().length < 3) {
      return AuthResult.error('Username must be at least 3 characters.');
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(username)) {
      return AuthResult.error(
          'Username may only contain letters, numbers, and underscores.');
    }
    if (!RegExp(r'^[\w.-]+@[\w.-]+\.\w+$').hasMatch(email)) {
      return AuthResult.error('Please enter a valid email address.');
    }
    if (password.length < 8) {
      return AuthResult.error('Password must be at least 8 characters.');
    }

    // Uniqueness check
    final existingUser = await _db.getUserByUsername(username.trim());
    if (existingUser != null) {
      return AuthResult.error('Username already taken.');
    }
    final existingEmail = await _db.getUserByEmail(email.trim().toLowerCase());
    if (existingEmail != null) {
      return AuthResult.error('Email already registered.');
    }

    final salt = _generateSalt();
    final hashed = _hashPassword(password, salt);

    final user = User(
      username: username.trim(),
      email: email.trim().toLowerCase(),
      hashedPassword: hashed,
      salt: salt,
      createdAt: DateTime.now(),
    );

    try {
      final id = await _db.insertUser(user);
      final created = user.copyWith(id: id);
      await _saveSession(id);
      return AuthResult.success(created);
    } catch (e) {
      return AuthResult.error('Registration failed. Please try again.');
    }
  }

  // ─── Login ───────────────────────────────────────────────────────────────────

  Future<AuthResult> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    if (usernameOrEmail.trim().isEmpty || password.isEmpty) {
      return AuthResult.error('Please enter both username and password.');
    }

    User? user;
    if (usernameOrEmail.contains('@')) {
      user = await _db.getUserByEmail(usernameOrEmail.trim().toLowerCase());
    } else {
      user = await _db.getUserByUsername(usernameOrEmail.trim());
    }

    if (user == null) {
      return AuthResult.error('Account not found.');
    }

    final hashed = _hashPassword(password, user.salt);
    if (hashed != user.hashedPassword) {
      return AuthResult.error('Incorrect password.');
    }

    await _saveSession(user.id!);
    return AuthResult.success(user);
  }

  // ─── Session ─────────────────────────────────────────────────────────────────

  Future<void> _saveSession(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, userId);
  }

  Future<User?> getSessionUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_sessionKey);
    if (userId == null) return null;
    return await _db.getUserById(userId);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}

class AuthResult {
  final bool success;
  final String? error;
  final User? user;

  AuthResult._({required this.success, this.error, this.user});

  factory AuthResult.success(User user) =>
      AuthResult._(success: true, user: user);

  factory AuthResult.error(String message) =>
      AuthResult._(success: false, error: message);
}
