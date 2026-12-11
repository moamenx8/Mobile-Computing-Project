import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/class_session.dart';

/// Stores the class schedule on the device with Hive.
///
/// Nothing here touches the network, so the schedule works fully in
/// airplane mode.
class ScheduleRepository {
  ScheduleRepository(this._box);

  static const String boxName = 'schedule';

  final Box<ClassSession> _box;

  /// Opens Hive and the schedule box. Call once from `main()`.
  static Future<ScheduleRepository> open() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(ClassSessionAdapter.adapterTypeId)) {
      Hive.registerAdapter(ClassSessionAdapter());
    }
    final box = await Hive.openBox<ClassSession>(boxName);
    return ScheduleRepository(box);
  }

  /// Rebuilds listeners whenever a class is added, edited or deleted.
  ValueListenable<Box<ClassSession>> listenable() => _box.listenable();

  /// All classes of one student, sorted Saturday → Friday, then by time.
  List<ClassSession> classesFor(String uid) {
    final list = _box.values.where((c) => c.ownerUid == uid).toList()
      ..sort(ClassSession.compare);
    return list;
  }

  List<ClassSession> classesOn(String uid, int weekday) =>
      classesFor(uid).where((c) => c.day == weekday).toList();

  /// Returns another class of the same student that overlaps [session], if any.
  ClassSession? findConflict(ClassSession session) {
    for (final other in classesFor(session.ownerUid)) {
      if (other.id != session.id && other.overlaps(session)) return other;
    }
    return null;
  }

  /// Add or update (Hive `put` with the same key overwrites).
  Future<void> save(ClassSession session) => _box.put(session.id, session);

  Future<void> delete(String id) => _box.delete(id);

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();
}
