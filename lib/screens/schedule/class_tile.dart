import 'package:flutter/material.dart';

import '../../models/class_session.dart';

/// One class shown as a card. Highlights the class that is on right now.
class ClassTile extends StatelessWidget {
  const ClassTile({super.key, required this.session, this.onTap, this.trailing});

  final ClassSession session;
  final VoidCallback? onTap;
  final Widget? trailing;

  bool _isNow(DateTime now) {
    final minutes = now.hour * 60 + now.minute;
    return now.weekday == session.day &&
        minutes >= session.startMinutes &&
        minutes < session.endMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isNow = _isNow(DateTime.now());

    return Card(
      color: isNow ? scheme.primaryContainer : null,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor:
              isNow ? scheme.primary : scheme.secondaryContainer,
          foregroundColor:
              isNow ? scheme.onPrimary : scheme.onSecondaryContainer,
          child: const Icon(Icons.menu_book_outlined),
        ),
        title: Text(
          session.courseName,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isNow ? scheme.onPrimaryContainer : null,
          ),
        ),
        subtitle: Text(
          '${session.timeRange}\nRoom ${session.room}${isNow ? '  ·  Happening now' : ''}',
          style: TextStyle(color: isNow ? scheme.onPrimaryContainer : null),
        ),
        isThreeLine: true,
        trailing: trailing,
      ),
    );
  }
}
