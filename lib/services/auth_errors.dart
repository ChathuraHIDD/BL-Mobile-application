import 'package:firebase_auth/firebase_auth.dart';

/// Turns Firebase errors into short, human-friendly messages.
String authErrorMessage(Object e) {
  if (e is AuthFailure) return e.message;
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address doesn\'t look right.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Incorrect login details. Please check and try again.';
      case 'email-already-in-use':
      case 'credential-already-in-use':
      case 'provider-already-linked':
        return 'An account already exists for these details. Please sign in instead.';
      case 'weak-password':
        return 'Please choose a stronger password (at least 8 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'invalid-verification-code':
        return 'The verification code is incorrect.';
      case 'session-expired':
      case 'code-expired':
        return 'The verification code has expired. Please request a new one.';
      case 'invalid-phone-number':
        return 'That phone number doesn\'t look right. Include your country code.';
      case 'quota-exceeded':
        return 'SMS limit reached. Please try again later.';
      case 'requires-recent-login':
        return 'For your security, please sign in again and retry.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled yet. Please contact support.';
    }
    return e.message ?? 'Something went wrong (${e.code}).';
  }
  return 'Something went wrong. Please try again.';
}

class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => message;
}
