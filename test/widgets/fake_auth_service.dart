import 'package:firebase_auth/firebase_auth.dart';
import 'package:smart_campus/services/auth_service.dart';
import 'package:smart_campus/utils/auth_errors.dart';

/// In-memory AuthService for widget tests (no Firebase needed).
class FakeAuthService implements AuthService {
  FakeAuthService({this.failWithCode});

  /// When set, sign-in and register fail with this Firebase error code.
  final String? failWithCode;

  int signInCalls = 0;
  int registerCalls = 0;

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  User? get currentUser => null;

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCalls++;
    if (failWithCode != null) throw AuthFailure(authErrorMessage(failWithCode!));
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    if (failWithCode != null) throw AuthFailure(authErrorMessage(failWithCode!));
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}
}
