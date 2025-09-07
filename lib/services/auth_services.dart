import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Sign up user with email and password
  static Future<User?> signupWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      print("Unexpected error: $e");
    }
    return null;
  }

  // Log in user with email and password
  static Future<User?> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      _handleAuthError(e);
    } catch (e) {
      print("Unexpected error: $e");
    }
    return null;
  }

  // Log out the current user
  static Future<void> logout() async {
    await _auth.signOut();
  }

  // Get current user
  static User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Handle authentication errors and show user-friendly error messages
  static void _handleAuthError(FirebaseAuthException e) {
    String message;
    switch (e.code) {
      case 'weak-password':
        message = 'The password is too weak. Please choose a stronger password.';
        break;
      case 'email-already-in-use':
        message = 'The email address is already in use. Please use a different email.';
        break;
      case 'user-not-found':
        message = 'No user found for this email. Please check your email.';
        break;
      case 'wrong-password':
        message = 'The password you entered is incorrect. Please try again.';
        break;
      case 'invalid-email':
        message = 'The email address is not valid. Please enter a valid email.';
        break;
      case 'network-request-failed':
        message = 'Network error. Please check your internet connection.';
        break;
      default:
        message = 'An unknown error occurred. Please try again later.';
    }
    // Show the error message (in a production app, use a proper error handling UI)
    print(message);  // You can show this message in a snackbar or dialog in the UI
  }
}
