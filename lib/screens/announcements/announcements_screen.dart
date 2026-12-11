import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app.dart';
import '../../models/announcement.dart';
import '../../services/announcement_repository.dart';
import '../../utils/sync.dart';
import '../../widgets/status_view.dart';

/// Live list of campus announcements from the Firebase Realtime Database.
///
/// The list is driven by a stream, so it changes on screen the moment an
/// announcement is added, edited or deleted — no pull-to-refresh needed.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.user});

  final User user;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  // Created once so rebuilds do not re-subscribe.
  late final Stream<List<Announcement>> _stream =
      context.read<AnnouncementRepository>().watchAll();

  Future<void> _delete(Announcement a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: Text('"${a.title}" will be removed for everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final result = await context.read<AnnouncementRepository>().delete(a.id);
      if (!mounted) return;
      showMessage(
        context,
        result == WriteResult.synced
            ? 'Announcement deleted'
            : 'Deleted offline — will sync when you are back online',
      );
    } catch (e) {
      if (mounted) showMessage(context, 'Could not delete: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcements'),
        actions: const [_LiveBadge()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            Navigator.of(context).pushNamed(AppRoutes.announcementForm),
        icon: const Icon(Icons.add_comment_outlined),
        label: const Text('New'),
      ),
      body: StreamBuilder<List<Announcement>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return StatusView(
              icon: Icons.error_outline,
              isError: true,
              title: 'Could not load announcements',
              message: '${snapshot.error}',
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading announcements',
              ),
            );
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return const StatusView(
              icon: Icons.campaign_outlined,
              title: 'No announcements yet',
              message: 'New announcements appear here instantly.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final a = items[i];
              return _AnnouncementCard(
                key: ValueKey(a.id),
                announcement: a,
                // Students can edit/delete only their own posts (enforced
                // again by the database rules). Console posts have no uid.
                canManage: a.isOwnedBy(widget.user.uid),
                onEdit: () => Navigator.of(context).pushNamed(
                  AppRoutes.announcementForm,
                  arguments: a,
                ),
                onDelete: () => _delete(a),
              );
            },
          );
        },
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 16),
      child: Semantics(
        label: 'Live updates on',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 10, color: scheme.tertiary),
            const SizedBox(width: 6),
            const ExcludeSemantics(child: Text('Live')),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    super.key,
    required this.announcement,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  final Announcement announcement;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = announcement;
    final isNew = DateTime.now().difference(a.timestamp).inHours < 24;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      a.title.isEmpty ? '(No title)' : a.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                if (canManage)
                  PopupMenuButton<String>(
                    tooltip: 'Options for ${a.title}',
                    onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (isNew)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'NEW',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onTertiaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Text(
                  [
                    relativeTime(a.timestamp),
                    if (a.author.isNotEmpty) a.author,
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Text(a.body, style: theme.textTheme.bodyLarge),
            ),
          ],
        ),
      ),
    );
  }
}
