/// Converts Firebase Authentication error codes into messages a student can
/// understand and act on.
///
/// Note: new Firebase projects have *email enumeration protection* switched on
/// by default. With it, a wrong password or an unknown email both come back as
/// `invalid-credential`, so the app cannot (and should not) say which one it was.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'That email address is not valid. Check it and try again.';
    case 'user-disabled':
      return 'This account has been disabled. Contact the campus IT office.';
    case 'user-not-found':
      return 'No account exists for this email. Tap "Create an account" to register.';
    case 'wrong-password':
      return 'Incorrect password. Try again or reset your password.';
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Incorrect email or password. Please try again.';
    case 'email-already-in-use':
      return 'An account already exists for this email. Try signing in instead.';
    case 'weak-password':
      return 'That password is too weak. Use at least 6 characters.';
    case 'operation-not-allowed':
      return 'Email/password sign-in is not enabled for this Firebase project.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a few minutes and try again.';
    case 'network-request-failed':
      return 'No internet connection. Connect and try again.';
    case 'missing-password':
      return 'Please enter your password.';
    case 'requires-recent-login':
      return 'Please sign out and sign in again, then retry.';
    default:
      return 'Something went wrong ($code). Please try again.';
  }
}

/// Thrown by the auth service with a ready-to-show message.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}
