import 'package:firebase_auth/firebase_auth.dart';

String? validateEmailAddress(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email address';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address';
  }
  return null;
}

enum AuthOperation { signIn, signUp, googleSignIn }

String authErrorMessage(
  FirebaseAuthException error, {
  required AuthOperation operation,
}) => switch (error.code) {
  'invalid-email' => 'Enter a valid email address.',
  'user-not-found' ||
  'wrong-password' ||
  'invalid-credential' => 'Email or password is incorrect.',
  'user-disabled' => 'This account has been disabled.',
  'email-already-in-use' => 'An account already exists for this email.',
  'weak-password' => 'Choose a stronger password.',
  'too-many-requests' => 'Too many attempts. Wait a moment and try again.',
  'network-request-failed' => 'Check your internet connection and try again.',
  'operation-not-allowed' =>
    operation == AuthOperation.googleSignIn
        ? 'Google sign-in is not enabled in Firebase yet.'
        : 'Email/password authentication is not enabled in Firebase yet.',
  'account-exists-with-different-credential' =>
    'An account already exists with a different sign-in method.',
  'requires-recent-login' => 'Sign in again before repeating that action.',
  _ =>
    operation == AuthOperation.signUp
        ? 'Could not create your account. Please try again.'
        : operation == AuthOperation.googleSignIn
        ? 'Google sign-in could not be completed. Please try again.'
        : 'Sign in failed. Please try again.',
};
