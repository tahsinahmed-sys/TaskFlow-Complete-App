import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthStateProvider extends ChangeNotifier {
  AuthStateProvider({FirebaseAuth? firebaseAuth, this.onBeforeSignOut})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance {
    _user = _firebaseAuth.currentUser;
    _subscription = _firebaseAuth.authStateChanges().listen(
      (user) {
        _user = user;
        _isInitialized = true;
        notifyListeners();
      },
      onError: (_) {
        _isInitialized = true;
        notifyListeners();
      },
    );
  }

  final FirebaseAuth _firebaseAuth;
  final Future<void> Function()? onBeforeSignOut;
  late final StreamSubscription<User?> _subscription;
  Future<void>? _googleInitialization;
  User? _user;
  bool _isInitialized = false;

  User? get user => _user;
  bool get isInitialized => _isInitialized;

  Future<void> signIn(String email, String password) async {
    await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUp(String email, String password) async {
    await _firebaseAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      await _firebaseAuth.signInWithPopup(GoogleAuthProvider());
      return;
    }
    final google = GoogleSignIn.instance;
    await (_googleInitialization ??= google.initialize());
    final account = await google.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    await _firebaseAuth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await onBeforeSignOut?.call();
    await _firebaseAuth.signOut();
    if (!kIsWeb && _googleInitialization != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } on GoogleSignInException {
        // Firebase is already signed out; a Google SDK cleanup failure should
        // not prevent the app from returning to its signed-out state.
      }
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
