import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../auth_config.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: kWebClientId,
  );

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _user = _auth.currentUser;
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      notifyListeners();
    });
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<bool> signInWithEmail(String email, String password) async {
    _clearError();
    _setLoading(true);
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      _setError(_mapAuthError(e.code, e.message));
      return false;
    } catch (e) {
      _setLoading(false);
      _setError('Sign in failed. Check your connection and try again.');
      return false;
    }
  }

  Future<bool> signUpWithEmail(String email, String password) async {
    _clearError();
    _setLoading(true);
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      _setError(_mapAuthError(e.code, e.message));
      return false;
    } catch (e) {
      _setLoading(false);
      _setError('Sign up failed. Check your connection and try again.');
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _clearError();
    _setLoading(true);
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _setLoading(false);
        return false;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      _setError(_mapAuthError(e.code, e.message));
      return false;
    } catch (e, stack) {
      _setLoading(false);
      debugPrint('Google sign-in error: $e\n$stack');
      final msg = e.toString();
      if (msg.contains('sign_in_failed') || msg.contains('ApiException: 10')) {
        _setError(
          'Google Sign-In failed. Add SHA-1 to Firebase (see README) and ensure '
          'webClientId is set in firebase_options.dart.',
        );
      } else {
        _setError('Google sign in failed: ${e.toString().split('\n').first}');
      }
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
    } finally {
      _setLoading(false);
    }
  }

  String _mapAuthError(String code, [String? message]) {
    switch (code) {
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Wrong password.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'email-already-in-use':
        return 'An account already exists with this email. Try signing in instead.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check your email and password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'operation-not-allowed':
        return 'Sign-in method is not enabled. Enable it in Firebase Console.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'requires-recent-login':
        return 'Please sign out and sign in again to continue.';
      default:
        return message?.isNotEmpty == true
            ? message!
            : 'Authentication failed. Please try again.';
    }
  }
}
