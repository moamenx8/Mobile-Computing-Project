/// A campus announcement stored in the Firebase Realtime Database at
/// `announcements/{id}` with the fields `title`, `body` and `timestamp`.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.author = '',
    this.authorUid = '',
  });

  final String id;
  final String title;
  final String body;
  final DateTime timestamp;

  /// Optional — announcements added from the Firebase console may not have
  /// these. Only the author (matching uid) may edit/delete in the app; the
  /// console can always edit everything.
  final String author;
  final String authorUid;

  bool isOwnedBy(String uid) => authorUid.isNotEmpty && authorUid == uid;

  /// Builds an announcement from a Realtime Database child.
  ///
  /// The parsing is deliberately forgiving because announcements can also be
  /// typed by hand in the Firebase console: `timestamp` may arrive as an int
  /// (milliseconds since epoch), a double, a numeric string or an ISO-8601
  /// string. Returns `null` if the value is not a map at all.
  static Announcement? fromRtdb(String id, Object? value) {
    if (value is! Map) return null;
    final map = Map<String, dynamic>.from(value);
    return Announcement(
      id: id,
      title: (map['title'] ?? '').toString().trim(),
      body: (map['body'] ?? '').toString().trim(),
      timestamp: parseTimestamp(map['timestamp']),
      author: (map['author'] ?? '').toString().trim(),
      authorUid: (map['authorUid'] ?? '').toString(),
    );
  }

  static DateTime parseTimestamp(Object? raw) {
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is double) return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    if (raw is String) {
      final asInt = int.tryParse(raw);
      if (asInt != null) return DateTime.fromMillisecondsSinceEpoch(asInt);
      final asDate = DateTime.tryParse(raw);
      if (asDate != null) return asDate.toLocal();
    }
    // Unknown / missing timestamp: treat as very old so it sorts last.
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
