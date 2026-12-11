import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/announcement.dart';
import 'models/app_user.dart';
import 'models/class_session.dart';
import 'screens/announcements/announcement_form_screen.dart';
import 'screens/auth/auth_gate.dart';
import 'screens/auth/register_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/schedule/class_form_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'services/announcement_repository.dart';
import 'services/auth_service.dart';
import 'services/schedule_repository.dart';
import 'services/settings_controller.dart';
import 'services/user_repository.dart';
import 'services/weather_service.dart';
import 'theme.dart';
import 'widgets/brand.dart';

/// Named routes used across the app.
class AppRoutes {
  AppRoutes._();
  static const String register = '/register';
  static const String classForm = '/schedule/class'; // args: ClassSession?
  static const String announcementForm = '/announcements/form'; // Announcement?
  static const String editProfile = '/profile/edit'; // args: AppUser
  static const String settings = '/settings';
}

class SmartCampusApp extends StatelessWidget {
  const SmartCampusApp({
    super.key,
    required this.settings,
    required this.schedule,
  });

  final SettingsController settings;
  final ScheduleRepository schedule;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsController>.value(value: settings),
        Provider<ScheduleRepository>.value(value: schedule),
        Provider<UserRepository>(create: (_) => UserRepository()),
        Provider<AuthService>(
          create: (ctx) =>
              FirebaseAuthService(users: ctx.read<UserRepository>()),
        ),
        Provider<AnnouncementRepository>(
          create: (_) => AnnouncementRepository(),
        ),
        Provider<WeatherService>(
          create: (_) => WeatherService(),
          dispose: (_, service) => service.dispose(),
        ),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatelessWidget {
  const _AppView();

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<SettingsController>().themeMode;
    return MaterialApp(
      title: AppBrand.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const AuthGate(),
      onGenerateRoute: onGenerateRoute,
    );
  }
}

Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  Widget page;
  switch (settings.name) {
    case AppRoutes.register:
      page = const RegisterScreen();
    case AppRoutes.classForm:
      page = ClassFormScreen(existing: settings.arguments as ClassSession?);
    case AppRoutes.announcementForm:
      page = AnnouncementFormScreen(
        existing: settings.arguments as Announcement?,
      );
    case AppRoutes.editProfile:
      page = EditProfileScreen(user: settings.arguments! as AppUser);
    case AppRoutes.settings:
      page = const SettingsScreen();
    default:
      return null;
  }
  return MaterialPageRoute<dynamic>(builder: (_) => page, settings: settings);
}
