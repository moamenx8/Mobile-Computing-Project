import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import '../../app.dart';
import '../../models/class_session.dart';
import '../../services/schedule_repository.dart';
import '../../widgets/status_view.dart';
import 'class_tile.dart';

/// Weekly class schedule stored in Hive — fully usable in airplane mode.
class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key, required this.uid});

  final String uid;

  Future<void> _delete(BuildContext context, ClassSession session) async {
    final repo = context.read<ScheduleRepository>();
    await repo.delete(session.id);
    if (!context.mounted) return;
    showMessage(
      context,
      '"${session.courseName}" deleted',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => repo.save(session),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, ClassSession s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete class?'),
        content: Text('Remove "${s.courseName}" on ${s.dayName}?'),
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
    return ok ?? false;
  }

  void _edit(BuildContext context, ClassSession s) =>
      Navigator.of(context).pushNamed(AppRoutes.classForm, arguments: s);

  @override
  Widget build(BuildContext context) {
    final repo = context.read<ScheduleRepository>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My schedule')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.classForm),
        icon: const Icon(Icons.add),
        label: const Text('Add class'),
      ),
      body: ValueListenableBuilder<Box<ClassSession>>(
        valueListenable: repo.listenable(),
        builder: (context, _, __) {
          final classes = repo.classesFor(uid);
          if (classes.isEmpty) {
            return const StatusView(
              icon: Icons.calendar_month_outlined,
              title: 'No classes yet',
              message: 'Tap "Add class" to build your weekly schedule. '
                  'It is saved on this phone and works without internet.',
            );
          }

          final children = <Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(Icons.offline_pin_outlined,
                      size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Saved on this device · works offline',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ];

          for (final day in ClassSession.weekOrder) {
            final dayClasses = classes.where((c) => c.day == day).toList();
            if (dayClasses.isEmpty) continue;
            children.add(Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
              child: Semantics(
                header: true,
                child: Text(
                  ClassSession.weekdayName(day),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ));
            for (final c in dayClasses) {
              children.add(Dismissible(
                key: ValueKey(c.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _confirmDelete(context, c),
                onDismissed: (_) => _delete(context, c),
                background: Container(
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.delete_outline,
                      color: theme.colorScheme.onErrorContainer),
                ),
                child: ClassTile(
                  session: c,
                  onTap: () => _edit(context, c),
                  // Menu = accessible alternative to swiping.
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Options for ${c.courseName}',
                    onSelected: (value) async {
                      if (value == 'edit') {
                        _edit(context, c);
                      } else if (await _confirmDelete(context, c) &&
                          context.mounted) {
                        await _delete(context, c);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              ));
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: children,
          );
        },
      ),
    );
  }
}
