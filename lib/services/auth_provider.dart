import 'dart:async';
import 'package:flutter/material.dart';
import 'auth_service.dart' show AuthService, UserProfile;

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  StreamSubscription<UserProfile?>? _authSubscription;

  UserProfile? _user;
  bool _isLoading = true;
  String? _errorMessage;

  UserProfile? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider(this._authService);

  void initializeAuth() {
    _authSubscription?.cancel();
    _authSubscription = _authService.onAuthStateChanged.listen(
      (UserProfile? userProfile) {
        _user = userProfile;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        _errorMessage = _cleanError(error);
        notifyListeners();
      },
    );
  }

  String _cleanError(dynamic error) {
    String msg = error.toString();
    if (msg.startsWith('Exception: ')) {
      msg = msg.substring('Exception: '.length);
    }
    return msg;
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loggedInUser = await _authService.signInWithEmailAndPassword(email, password);
      _isLoading = false;
      if (loggedInUser == null) {
        _errorMessage = 'Authentication failed. Please check your credentials.';
        notifyListeners();
        return false;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _cleanError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String email, String password, String name, String role) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final registeredUser = await _authService.registerWithEmailAndPassword(
        email,
        password,
        name,
        role,
      );
      _isLoading = false;
      if (registeredUser == null) {
        _errorMessage = 'Registration failed. Please check details.';
        notifyListeners();
        return false;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = _cleanError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    await _authService.signOut();
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
