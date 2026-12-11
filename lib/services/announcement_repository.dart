import 'package:firebase_database/firebase_database.dart';

import '../config/campus_config.dart';
import '../models/announcement.dart';
import '../utils/sync.dart';

/// Campus announcements in the Firebase Realtime Database.
///
/// Data shape:
/// ```json
/// "announcements": {
///   "-NxAbc123": { "title": "...", "body": "...", "timestamp": 1733580000000 }
/// }
/// ```
class AnnouncementRepository {
  AnnouncementRepository({FirebaseDatabase? database})
      : _ref = (database ?? FirebaseDatabase.instance)
            .ref(CampusConfig.announcementsPath);

  final DatabaseReference _ref;

  /// A live list, newest first. `onValue` fires immediately with the current
  /// data and again on every add / edit / delete — from this app, another
  /// phone, or the Firebase console — so the UI never needs a refresh.
  Stream<List<Announcement>> watchAll() {
    return _ref.onValue.map((event) {
      final list = <Announcement>[];
      // Iterating `children` (instead of casting `value` to a Map) also works
      // when console-made keys like "1", "2" make the RTDB return a List.
      for (final child in event.snapshot.children) {
        final a = Announcement.fromRtdb(child.key ?? '', child.value);
        if (a != null) list.add(a);
      }
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  Future<WriteResult> add({
    required String title,
    required String body,
    required String author,
    required String authorUid,
  }) {
    final newRef = _ref.push();
    return awaitWrite(newRef.set({
      'title': title.trim(),
      'body': body.trim(),
      'timestamp': ServerValue.timestamp,
      'author': author,
      'authorUid': authorUid,
    }));
  }

  /// Edits the text but keeps the original timestamp (and list position).
  Future<WriteResult> update({
    required String id,
    required String title,
    required String body,
  }) {
    return awaitWrite(_ref.child(id).update({
      'title': title.trim(),
      'body': body.trim(),
      'editedAt': ServerValue.timestamp,
    }));
  }

  Future<WriteResult> delete(String id) => awaitWrite(_ref.child(id).remove());
}
