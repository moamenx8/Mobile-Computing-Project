import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/schedule_repository.dart';
import 'services/settings_controller.dart';
import 'widgets/setup_error_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1) Local storage first — these never need the internet.
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsController(prefs);
  final schedule = await ScheduleRepository.open();

  // 2) Firebase.
  try {
    await _initFirebase();
    if (!kIsWeb) {
      // Cache announcements on disk so the last-seen list is still shown
      // offline, and queued writes survive an app restart.
      FirebaseDatabase.instance.setPersistenceEnabled(true);
    }
  } catch (e) {
    runApp(SetupErrorApp(error: e));
    return;
  }

  runApp(SmartCampusApp(settings: settings, schedule: schedule));
}

/// Uses lib/firebase_options.dart (made by `flutterfire configure`).
/// If that file is still the placeholder, Android falls back to
/// android/app/google-services.json, which flutterfire also creates.
Future<void> _initFirebase() async {
  FirebaseOptions? options;
  try {
    options = DefaultFirebaseOptions.currentPlatform;
  } on UnsupportedError {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) rethrow;
  }
  await Firebase.initializeApp(options: options);
}
