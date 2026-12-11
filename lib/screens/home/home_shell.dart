import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../services/user_repository.dart';
import '../announcements/announcements_screen.dart';
import '../campus_info/campus_info_screen.dart';
import '../profile/profile_screen.dart';
import '../schedule/schedule_screen.dart';
import 'home_screen.dart';

/// Main screen after login: five tabs behind a bottom navigation bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});

  final User user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.calendar_month_outlined),
      selectedIcon: Icon(Icons.calendar_month),
      label: 'Schedule',
    ),
    NavigationDestination(
      icon: Icon(Icons.campaign_outlined),
      selectedIcon: Icon(Icons.campaign),
      label: 'News',
    ),
    NavigationDestination(
      icon: Icon(Icons.wb_sunny_outlined),
      selectedIcon: Icon(Icons.wb_sunny),
      label: 'Campus',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profile',
    ),
  ];

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final uid = widget.user.uid;
    final mq = MediaQuery.of(context);

    return StreamProvider<AppUser?>(
      create: (ctx) => ctx.read<UserRepository>().watchUser(uid),
      initialData: null,
      catchError: (_, __) => null,
      child: Scaffold(
        // IndexedStack keeps each tab's state (scroll position, loaded
        // weather) when switching tabs.
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(user: widget.user, onNavigate: _goTo),
            ScheduleScreen(uid: uid),
            AnnouncementsScreen(user: widget.user),
            const CampusInfoScreen(),
            ProfileScreen(user: widget.user),
          ],
        ),
        // Labels in the bar are capped at 1.3× so five tabs still fit; all
        // other text in the app scales freely with the system font size.
        bottomNavigationBar: MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3),
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _goTo,
            destinations: _destinations,
          ),
        ),
      ),
    );
  }
}
