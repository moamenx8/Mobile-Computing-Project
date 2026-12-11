import 'dart:async';

/// Result of a Firebase write that may be queued while offline.
enum WriteResult { synced, queuedOffline }

/// Firestore and the Realtime Database both apply writes to their local cache
/// immediately (so streams update at once), but the returned Future only
/// completes when the *server* confirms. While offline that can take forever.
///
/// This waits a short time for the server; if it does not answer, the write
/// stays queued and Firebase sends it automatically when the connection
/// returns. Real errors (e.g. permission denied) are still thrown.
Future<WriteResult> awaitWrite(
  Future<void> write, {
  Duration timeout = const Duration(seconds: 6),
}) async {
  try {
    await write.timeout(timeout);
    return WriteResult.synced;
  } on TimeoutException {
    // Keep listening so a later error does not become an unhandled exception.
    unawaited(write.catchError((Object _) {}));
    return WriteResult.queuedOffline;
  }
}

/// Short, friendly relative time: "just now", "5 min ago", "Yesterday", "3 Dec".
String relativeTime(DateTime time, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final diff = current.difference(time);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24 && current.day == time.day) {
    return '${diff.inHours} h ago';
  }
  final yesterday = DateTime(current.year, current.month, current.day - 1);
  if (time.year == yesterday.year &&
      time.month == yesterday.month &&
      time.day == yesterday.day) {
    return 'Yesterday';
  }
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final base = '${time.day} ${months[time.month - 1]}';
  return time.year == current.year ? base : '$base ${time.year}';
}
