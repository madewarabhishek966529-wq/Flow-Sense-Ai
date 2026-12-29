import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  static const _uuid = Uuid();
  static const Duration defaultSessionTtl = Duration(hours: 24);

  UserModel? _currentUser;
  DateTime? _sessionExpiresAt;
  bool _isLoading = false;
  bool _sessionExpired = false;
  String? _lastError;

  UserModel? get currentUser => isAuthenticated ? _currentUser : null;
  bool get isSessionExpired =>
      _currentUser != null &&
      _sessionExpiresAt != null &&
      DateTime.now().isAfter(_sessionExpiresAt!);
  bool get isAuthenticated => _currentUser != null && !isSessionExpired;
  bool get isLoading => _isLoading;
  bool get sessionExpired => _sessionExpired;
  String? get lastError => _lastError;

  AuthService({bool autoLoginDemo = true}) {
    // shortcut: local demo session until real Firebase/OAuth backend is added;
    // upgrade to flutter_secure_storage (mobile) or HttpOnly cookies (web).
    if (autoLoginDemo) {
      _currentUser = UserModel(
        id: 'usr_demo_101',
        email: 'alex.designer@flowsense.ai',
        displayName: 'Alex Rivers',
        plan: 'Pro Enterprise AI',
      );
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
    }
  }

  /// Checks session expiry and forces logout + redirect when expired.
  bool verifySession() {
    if (isSessionExpired) {
      _currentUser = null;
      _sessionExpiresAt = null;
      _sessionExpired = true;
      notifyListeners();
      return false;
    }
    return isAuthenticated;
  }

  void expireSession() {
    _currentUser = null;
    _sessionExpiresAt = null;
    _sessionExpired = true;
    notifyListeners();
  }

  void clearError() {
    if (_lastError != null) {
      _lastError = null;
      notifyListeners();
    }
  }

  Future<bool> signInAsDemo() async {
    if (_isLoading) return false;
    _isLoading = true;
    _lastError = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      await Future.delayed(const Duration(milliseconds: 250));
      _currentUser = UserModel(
        id: 'usr_demo_101',
        email: 'alex.designer@flowsense.ai',
        displayName: 'Alex Rivers',
        plan: 'Pro Enterprise AI',
      );
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
      return true;
    } catch (_) {
      _lastError = 'Unable to start demo session. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    if (_isLoading) return false;
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@') || password.length < 6) {
      _lastError = 'Enter a valid email address and password (min 6 characters).';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _lastError = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      await Future.delayed(const Duration(milliseconds: 400));
      final localName = cleanEmail.split('@').first.trim();
      _currentUser = UserModel(
        id: 'usr_${_uuid.v4()}',
        email: cleanEmail,
        displayName: localName.isEmpty ? 'UX Designer' : localName,
      );
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
      return true;
    } catch (_) {
      _lastError = 'Sign-in failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithGoogle() async {
    if (_isLoading) return false;
    _isLoading = true;
    _lastError = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      _currentUser = UserModel(
        id: 'usr_google_1',
        email: 'alex.rivers.ux@gmail.com',
        displayName: 'Alex Rivers (Google)',
      );
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
      return true;
    } catch (_) {
      _lastError = 'Google sign-in failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> registerUser(String name, String email, String password) async {
    if (_isLoading) return false;
    final cleanName = name.trim();
    final cleanEmail = email.trim();
    if (cleanName.length < 2 || !cleanEmail.contains('@') || password.length < 8) {
      _lastError = 'Provide your name, a valid email, and a password of at least 8 characters.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _lastError = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      await Future.delayed(const Duration(milliseconds: 400));
      _currentUser = UserModel(
        id: 'usr_${_uuid.v4()}',
        email: cleanEmail,
        displayName: cleanName,
      );
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
      return true;
    } catch (_) {
      _lastError = 'Account registration failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    if (_isLoading) return false;
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      _lastError = 'Enter a valid email address.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      await Future.delayed(const Duration(milliseconds: 350));
      return true;
    } catch (_) {
      _lastError = 'Could not send reset link. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _currentUser = null;
    _sessionExpiresAt = null;
    _sessionExpired = false;
    _lastError = null;
    notifyListeners();
  }
}
