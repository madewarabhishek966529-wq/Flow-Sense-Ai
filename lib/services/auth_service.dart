import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;

  AuthService() {
    // Auto-login with default demo account for immediate seamless usage out-of-the-box
    _currentUser = UserModel(
      id: 'usr_demo_101',
      email: 'alex.designer@flowsense.ai',
      displayName: 'Alex Rivers',
      plan: 'Pro Enterprise AI',
    );
  }

  Future<bool> signInWithEmail(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 600));

    _currentUser = UserModel(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      displayName: email.split('@').first,
    );

    _isLoading = false;
    notifyListeners();
    return true;
  }

  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 800));

    _currentUser = UserModel(
      id: 'usr_google_1',
      email: 'alex.rivers.ux@gmail.com',
      displayName: 'Alex Rivers (Google)',
      photoUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
    );

    _isLoading = false;
    notifyListeners();
    return true;
  }

  Future<bool> registerUser(String name, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 600));

    _currentUser = UserModel(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      displayName: name,
    );

    _isLoading = false;
    notifyListeners();
    return true;
  }

  Future<void> sendPasswordReset(String email) async {
    await Future.delayed(const Duration(milliseconds: 400));
  }

  Future<void> signOut() async {
    _currentUser = null;
    notifyListeners();
  }
}
