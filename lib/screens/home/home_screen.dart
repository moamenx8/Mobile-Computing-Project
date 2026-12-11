import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import '../../app.dart';
import '../../models/announcement.dart';
import '../../models/app_user.dart';
import '../../models/class_session.dart';
import '../../services/announcement_repository.dart';
import '../../services/schedule_repository.dart';
import '../../utils/sync.dart';
import '../../widgets/brand.dart';
import '../../widgets/user_avatar.dart';
import '../schedule/class_tile.dart';

/// Dashboard: greeting, today's classes and the latest announcements.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.user, required this.onNavigate});

  final User user;
  final ValueChanged<int> onNavigate;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AppUser?>();
    final name = profile?.name.isNotEmpty == true
        ? profile!.name
        : (user.displayName ?? '');
    final firstName = name.split(' ').first;
    final theme = Theme.of(context);
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const BrandWordmark(),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.settings),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Greeting card on the brand gradient
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppBrand.gradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppBrand.teal.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // Amber ring around the profile picture
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppBrand.amber,
                    shape: BoxShape.circle,
                  ),
                  child: UserAvatar(
                    photoUrl: profile?.photoUrl ?? '',
                    name: name,
                    email: user.email ?? '',
                    radius: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        firstName.isEmpty
                            ? '${_greeting()}!'
                            : '${_greeting()}, $firstName!',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ClassSession.weekdayName(today.weekday)}, '
                        '${today.day}/${today.month}/${today.year}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Today's classes (Hive — works offline)
          _SectionHeader(
            title: "Today's classes",
            actionLabel: 'Full schedule',
            onAction: () => onNavigate(1),
          ),
          _TodayClasses(uid: user.uid, weekday: today.weekday),
          const SizedBox(height: 24),

          // Latest announcements (Realtime Database — live)
          _SectionHeader(
            title: 'Latest announcements',
            actionLabel: 'See all',
            onAction: () => onNavigate(2),
          ),
          const _LatestAnnouncements(),
          const SizedBox(height: 24),

          // Quick actions
          Text('Quick actions', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.add),
                label: const Text('Add a class'),
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.classForm),
              ),
              ActionChip(
                avatar: const Icon(Icons.wb_sunny_outlined),
                label: const Text('Campus weather'),
                onPressed: () => onNavigate(3),
              ),
              ActionChip(
                avatar: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
                onPressed: profile == null
                    ? null
                    : () => Navigator.of(context)
                        .pushNamed(AppRoutes.editProfile, arguments: profile),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    // Wrap (not Row) so the button drops to a new line with large fonts.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _TodayClasses extends StatelessWidget {
  const _TodayClasses({required this.uid, required this.weekday});

  final String uid;
  final int weekday;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<ScheduleRepository>();
    return ValueListenableBuilder<Box<ClassSession>>(
      valueListenable: repo.listenable(),
      builder: (context, _, __) {
        final classes = repo.classesOn(uid, weekday);
        if (classes.isEmpty) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.event_available),
              title: Text('No classes today'),
              subtitle: Text('Enjoy your free day!'),
            ),
          );
        }
        return Column(
          children: [for (final c in classes) ClassTile(session: c)],
        );
      },
    );
  }
}

class _LatestAnnouncements extends StatefulWidget {
  const _LatestAnnouncements();

  @override
  State<_LatestAnnouncements> createState() => _LatestAnnouncementsState();
}

class _LatestAnnouncementsState extends State<_LatestAnnouncements> {
  late final Stream<List<Announcement>> _stream =
      context.read<AnnouncementRepository>().watchAll();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Announcement>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.error_outline),
              title: Text('Could not load announcements'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final latest = snapshot.data!.take(3).toList();
        if (latest.isEmpty) {
          return const Card(
            child: ListTile(
              leading: Icon(Icons.campaign_outlined),
              title: Text('No announcements yet'),
            ),
          );
        }
        return Column(
          children: [
            for (final a in latest)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    '${relativeTime(a.timestamp)} · ${a.body}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
