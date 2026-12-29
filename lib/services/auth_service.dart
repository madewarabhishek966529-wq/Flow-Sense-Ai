import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/config/app_environment.dart';
import '../core/utils/app_logger.dart';
import '../core/utils/crypto_utils.dart';
import '../core/utils/validators.dart';
import '../models/user_model.dart';

class _LocalAccountRecord {
  final UserModel user;
  final String saltHex;
  final String passwordHash;

  _LocalAccountRecord({
    required this.user,
    required this.saltHex,
    required this.passwordHash,
  });
}

class AuthService extends ChangeNotifier {
  static const _uuid = Uuid();
  static const Duration defaultSessionTtl = Duration(hours: 24);

  final Map<String, _LocalAccountRecord> _accountsByEmail = {};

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

  /// External OAuth and SMTP reset services require configured server backends.
  bool get isGoogleOAuthConfigured => false;
  bool get isPasswordResetConfigured => false;
  int get registeredAccountCount => _accountsByEmail.length;

  /// Production always starts signed out. Demo auto-login is banned outside automated tests.
  AuthService({bool autoLoginDemo = false}) {
    if (autoLoginDemo) {
      AppEnvironment.assertDemoAllowed('AuthService(autoLoginDemo: true)');
      _currentUser = UserModel(
        id: 'usr_test_fixture_1',
        email: 'fixture.user@test.invalid',
        displayName: 'Test Fixture User',
        plan: 'Test Fixture',
      );
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
    }
  }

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

  /// Strictly banned outside automated tests.
  Future<bool> signInAsDemo() async {
    AppEnvironment.assertDemoAllowed('AuthService.signInAsDemo');
    if (_isLoading) return false;
    _isLoading = true;
    _lastError = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      _currentUser = UserModel(
        id: 'usr_test_fixture_1',
        email: 'fixture.user@test.invalid',
        displayName: 'Test Fixture User',
        plan: 'Test Fixture',
      );
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Real local account registration with salted SHA-256 credential hashing.
  Future<bool> registerUser(String name, String email, String password) async {
    if (_isLoading) return false;
    final nameErr = Validators.validateDisplayName(name);
    final emailErr = Validators.validateEmail(email);
    final passErr = Validators.validatePassword(password, isRegistration: true);
    if (nameErr != null || emailErr != null || passErr != null) {
      _lastError = nameErr ?? emailErr ?? passErr;
      notifyListeners();
      return false;
    }

    final normalizedEmail = email.trim().toLowerCase();
    if (_accountsByEmail.containsKey(normalizedEmail)) {
      _lastError = 'An account with this email already exists. Please sign in instead.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _lastError = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      final salt = CryptoUtils.generateSaltHex();
      final hash = CryptoUtils.hashPassword(password, salt);
      final user = UserModel(
        id: 'usr_${_uuid.v4()}',
        email: normalizedEmail,
        displayName: name.trim(),
        plan: 'Local Workspace',
      );
      _accountsByEmail[normalizedEmail] = _LocalAccountRecord(
        user: user,
        saltHex: salt,
        passwordHash: hash,
      );
      _currentUser = user;
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
      AppLogger.info('auth_register_success', {'userId': user.id});
      return true;
    } catch (e, st) {
      AppLogger.error('auth_register_failed', error: e, stackTrace: st);
      _lastError = 'Account registration failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Real local credential verification against salted password hashes.
  Future<bool> signInWithEmail(String email, String password) async {
    if (_isLoading) return false;
    final emailErr = Validators.validateEmail(email);
    final passErr = Validators.validatePassword(password);
    if (emailErr != null || passErr != null) {
      _lastError = emailErr ?? passErr;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _lastError = null;
    _sessionExpired = false;
    notifyListeners();
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final record = _accountsByEmail[normalizedEmail];
      if (record == null) {
        _lastError = 'Invalid email or password.';
        AppLogger.warn('auth_signin_rejected', {'reason': 'unknown_account'});
        return false;
      }

      final candidateHash = CryptoUtils.hashPassword(password, record.saltHex);
      if (!CryptoUtils.constantTimeEquals(candidateHash, record.passwordHash)) {
        _lastError = 'Invalid email or password.';
        AppLogger.warn('auth_signin_rejected', {'reason': 'bad_password'});
        return false;
      }

      _currentUser = record.user;
      _sessionExpiresAt = DateTime.now().add(defaultSessionTtl);
      AppLogger.info('auth_signin_success', {'userId': record.user.id});
      return true;
    } catch (e, st) {
      AppLogger.error('auth_signin_failed', error: e, stackTrace: st);
      _lastError = 'Sign-in failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Banned fake flow: never fabricates a Google user without real OAuth configuration.
  Future<bool> signInWithGoogle() async {
    _lastError = 'Google Sign-In is not configured for this build. Use email registration/sign-in.';
    notifyListeners();
    return false;
  }

  /// Banned fake flow: never claims a reset email was sent without an email backend.
  Future<bool> sendPasswordReset(String email) async {
    _lastError =
        'Email password reset is unavailable in local-only mode. Configure an auth backend to enable it.';
    notifyListeners();
    return false;
  }

  Future<void> signOut() async {
    _currentUser = null;
    _sessionExpiresAt = null;
    _sessionExpired = false;
    _lastError = null;
    notifyListeners();
  }

  /// Privacy right to erasure: permanently removes current user's local credentials & session.
  Future<void> deleteCurrentAccount() async {
    final user = _currentUser;
    if (user != null) {
      _accountsByEmail.remove(user.email.toLowerCase());
      AppLogger.info('auth_account_deleted', {'userId': user.id});
    }
    await signOut();
  }
}
