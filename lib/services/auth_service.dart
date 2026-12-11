import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../utils/auth_errors.dart';
import 'user_repository.dart';

/// Authentication contract used by the UI. Keeping it abstract lets the
/// widget tests use a fake without touching Firebase.
abstract class AuthService {
  /// Emits the signed-in user, or null when signed out. Firebase Auth keeps
  /// the session on the device, so after an app restart this emits the saved
  /// user straight away — that is what keeps the student signed in.
  Stream<User?> authStateChanges();

  User? get currentUser;

  Future<void> register({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({
    required UserRepository users,
    FirebaseAuth? auth,
  })  : _users = users,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  final UserRepository _users;

  @override
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final UserCredential cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(authErrorMessage(e.code));
    }

    final user = cred.user!;
    // Requirement 3: create users/{uid} with name, email, photoUrl, createdAt.
    try {
      await user.updateDisplayName(name.trim());
      await _users.createUserDocument(
        uid: user.uid,
        name: name,
        email: email,
      );
    } catch (e) {
      // The account exists even if this fails; ensureUserDocument() will
      // create the profile on the next sign-in or when the profile opens.
      debugPrint('Profile creation failed, will retry later: $e');
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user != null) {
        // Fire-and-forget: do not block sign-in on this.
        _users
            .ensureUserDocument(
              uid: user.uid,
              email: user.email ?? email.trim(),
              displayName: user.displayName,
            )
            .catchError((Object e) => debugPrint('ensureUserDocument: $e'));
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(authErrorMessage(e.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(authErrorMessage(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
