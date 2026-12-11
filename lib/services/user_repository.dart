import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/campus_config.dart';
import '../models/app_user.dart';
import '../utils/sync.dart';

/// Reads and writes user profiles in Cloud Firestore (`users/{uid}`).
class UserRepository {
  UserRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection(CampusConfig.usersCollection).doc(uid);

  /// Called once, right after registration. The uid is the document ID.
  Future<void> createUserDocument({
    required String uid,
    required String name,
    required String email,
  }) {
    return _doc(uid).set({
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'photoUrl': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Self-healing: if registration succeeded in Auth but the profile write
  /// failed (e.g. the app was closed), create the missing document now.
  Future<void> ensureUserDocument({
    required String uid,
    required String email,
    String? displayName,
  }) async {
    final snap = await _doc(uid).get();
    if (snap.exists) return;
    await createUserDocument(
      uid: uid,
      name: (displayName == null || displayName.trim().isEmpty)
          ? email.split('@').first
          : displayName,
      email: email,
    );
  }

  /// Live profile updates. Emits `null` while the document does not exist.
  Stream<AppUser?> watchUser(String uid) {
    return _doc(uid).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      // createdAt may be null for a moment while the server timestamp is
      // pending; AppUser handles that.
      return AppUser.fromMap(uid, data);
    });
  }

  /// Updates the editable fields (name and photo URL) only.
  Future<WriteResult> updateProfile(AppUser user) {
    return awaitWrite(_doc(user.uid).update(user.toUpdateMap()));
  }
}
