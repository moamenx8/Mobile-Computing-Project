import 'package:hive/hive.dart';

/// One class in the student's weekly schedule, stored locally in Hive.
///
/// Required fields from the brief: course name, day, time, room.
/// Time is stored as minutes after midnight (start and end) so that it is
/// easy to sort and does not depend on time zones or locales.
class ClassSession {
  const ClassSession({
    required this.id,
    required this.ownerUid,
    required this.courseName,
    required this.day,
    required this.startMinutes,
    required this.endMinutes,
    required this.room,
  });

  /// Unique id (also used as the Hive key).
  final String id;

  /// The Firebase uid of the student who owns this class, so two accounts on
  /// the same phone never see each other's schedule.
  final String ownerUid;

  final String courseName;

  /// 1 = Monday … 7 = Sunday (same as [DateTime.weekday]).
  final int day;

  final int startMinutes;
  final int endMinutes;
  final String room;

  String get dayName => weekdayName(day);
  String get timeRange =>
      '${formatMinutes(startMinutes)} – ${formatMinutes(endMinutes)}';

  ClassSession copyWith({
    String? courseName,
    int? day,
    int? startMinutes,
    int? endMinutes,
    String? room,
  }) =>
      ClassSession(
        id: id,
        ownerUid: ownerUid,
        courseName: courseName ?? this.courseName,
        day: day ?? this.day,
        startMinutes: startMinutes ?? this.startMinutes,
        endMinutes: endMinutes ?? this.endMinutes,
        room: room ?? this.room,
      );

  /// True if this class overlaps [other] on the same day.
  bool overlaps(ClassSession other) =>
      day == other.day &&
      startMinutes < other.endMinutes &&
      other.startMinutes < endMinutes;

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Egyptian universities usually start the week on Saturday.
  static const List<int> weekOrder = [
    DateTime.saturday,
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  ];

  static const _names = {
    DateTime.monday: 'Monday',
    DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday',
    DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday',
    DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };

  static String weekdayName(int day) => _names[day] ?? 'Unknown';

  /// 13:05 -> "1:05 PM"
  static String formatMinutes(int minutes) {
    final h24 = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    final period = h24 < 12 ? 'AM' : 'PM';
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  /// Sorts by week order (Saturday first), then by start time.
  static int compare(ClassSession a, ClassSession b) {
    final byDay = weekOrder.indexOf(a.day).compareTo(weekOrder.indexOf(b.day));
    if (byDay != 0) return byDay;
    return a.startMinutes.compareTo(b.startMinutes);
  }
}

/// Hand-written Hive adapter (no build_runner / code generation needed).
///
/// A version byte is written first so the format can evolve later without
/// breaking schedules already saved on students' phones.
class ClassSessionAdapter extends TypeAdapter<ClassSession> {
  static const int adapterTypeId = 0;
  static const int _formatVersion = 1;

  @override
  final int typeId = adapterTypeId;

  @override
  ClassSession read(BinaryReader reader) {
    reader.readByte(); // format version (currently always 1)
    return ClassSession(
      id: reader.readString(),
      ownerUid: reader.readString(),
      courseName: reader.readString(),
      day: reader.readInt(),
      startMinutes: reader.readInt(),
      endMinutes: reader.readInt(),
      room: reader.readString(),
    );
  }

  @override
  void write(BinaryWriter writer, ClassSession obj) {
    writer
      ..writeByte(_formatVersion)
      ..writeString(obj.id)
      ..writeString(obj.ownerUid)
      ..writeString(obj.courseName)
      ..writeInt(obj.day)
      ..writeInt(obj.startMinutes)
      ..writeInt(obj.endMinutes)
      ..writeString(obj.room);
  }
}
