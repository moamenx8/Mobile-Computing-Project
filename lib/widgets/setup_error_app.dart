import 'package:flutter/material.dart';

/// Shown instead of the app when Firebase could not start — almost always
/// because `flutterfire configure` has not been run yet.
class SetupErrorApp extends StatelessWidget {
  const SetupErrorApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1A4D8F)),
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(Icons.cloud_off, size: 56),
              const SizedBox(height: 16),
              const Text(
                'Firebase is not configured',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Run these commands in the project folder, then restart the app:',
              ),
              const SizedBox(height: 12),
              const SelectableText(
                'dart pub global activate flutterfire_cli\nflutterfire configure',
                style: TextStyle(fontFamily: 'monospace'),
              ),
              const SizedBox(height: 16),
              Text('Details: $error'),
            ],
          ),
        ),
      ),
    );
  }
}
