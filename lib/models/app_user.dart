import 'package:cloud_firestore/cloud_firestore.dart';

/// A user profile stored in Firestore at `users/{uid}`.
///
/// Fields required by the brief: name, email, photoUrl, createdAt.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.photoUrl,
    this.createdAt,
  });

  final String uid;
  final String name;
  final String email;

  /// A public image URL (no Firebase Storage). Empty string = no photo.
  final String photoUrl;

  /// Null only for a split second after registration, while the
  /// server timestamp has not come back from Firestore yet.
  final DateTime? createdAt;

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return AppUser(
      uid: uid,
      name: (map['name'] as String?)?.trim() ?? '',
      email: (map['email'] as String?) ?? '',
      photoUrl: (map['photoUrl'] as String?)?.trim() ?? '',
      createdAt: created is Timestamp
          ? created.toDate()
          : created is DateTime
              ? created
              : null,
    );
  }

  /// Map used when *updating* a profile. `createdAt` is written once, by the
  /// repository, with a server timestamp — never overwritten here.
  Map<String, dynamic> toUpdateMap() => {
        'name': name,
        'photoUrl': photoUrl,
      };

  AppUser copyWith({String? name, String? photoUrl}) => AppUser(
        uid: uid,
        name: name ?? this.name,
        email: email,
        photoUrl: photoUrl ?? this.photoUrl,
        createdAt: createdAt,
      );
}
