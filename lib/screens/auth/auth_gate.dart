import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../home/home_shell.dart';
import 'login_screen.dart';

/// Decides what to show based on the Firebase Auth state.
///
/// Firebase Auth stores the session on the device, so when the app is closed
/// and reopened `authStateChanges()` immediately emits the saved user and the
/// student lands on the Home screen without logging in again — even offline.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      initialData: auth.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null &&
            snapshot.connectionState == ConnectionState.waiting) {
          // First event not received yet: avoid flashing the login screen.
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (user == null) return const LoginScreen();
        // A new key per user resets all tab state when accounts change.
        return HomeShell(key: ValueKey(user.uid), user: user);
      },
    );
  }
}
