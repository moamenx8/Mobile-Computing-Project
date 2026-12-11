import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:smart_campus/models/class_session.dart';

ClassSession session({
  String id = '1',
  int day = DateTime.sunday,
  int start = 9 * 60,
  int end = 10 * 60 + 30,
  String name = 'Mobile Computing',
}) =>
    ClassSession(
      id: id,
      ownerUid: 'uid-1',
      courseName: name,
      day: day,
      startMinutes: start,
      endMinutes: end,
      room: 'B-204',
    );

void main() {
  group('ClassSession helpers', () {
    test('formatMinutes uses a 12-hour clock', () {
      expect(ClassSession.formatMinutes(0), '12:00 AM');
      expect(ClassSession.formatMinutes(9 * 60 + 5), '9:05 AM');
      expect(ClassSession.formatMinutes(12 * 60), '12:00 PM');
      expect(ClassSession.formatMinutes(13 * 60 + 30), '1:30 PM');
    });

    test('timeRange and dayName', () {
      final s = session();
      expect(s.timeRange, '9:00 AM – 10:30 AM');
      expect(s.dayName, 'Sunday');
    });

    test('overlaps only on the same day and overlapping times', () {
      final a = session(start: 9 * 60, end: 10 * 60);
      expect(a.overlaps(session(id: '2', start: 9 * 60 + 30, end: 11 * 60)), isTrue);
      expect(a.overlaps(session(id: '2', start: 10 * 60, end: 11 * 60)), isFalse,
          reason: 'back-to-back classes do not overlap');
      expect(a.overlaps(session(id: '2', day: DateTime.monday)), isFalse);
    });

    test('compare sorts Saturday first, then by start time', () {
      final list = [
        session(id: 'mon', day: DateTime.monday),
        session(id: 'sun-late', day: DateTime.sunday, start: 14 * 60, end: 15 * 60),
        session(id: 'sat', day: DateTime.saturday),
        session(id: 'sun-early', day: DateTime.sunday, start: 8 * 60, end: 9 * 60),
      ]..sort(ClassSession.compare);
      expect(list.map((s) => s.id), ['sat', 'sun-early', 'sun-late', 'mon']);
    });
  });

  group('ClassSessionAdapter (Hive)', () {
    late Directory dir;

    setUpAll(() {
      dir = Directory.systemTemp.createTempSync('hive_test');
      Hive.init(dir.path);
      Hive.registerAdapter(ClassSessionAdapter());
    });

    tearDownAll(() async {
      await Hive.close();
      dir.deleteSync(recursive: true);
    });

    test('a class survives closing and reopening the box (app restart)', () async {
      var box = await Hive.openBox<ClassSession>('schedule_test');
      await box.put('1', session());
      await box.close();

      box = await Hive.openBox<ClassSession>('schedule_test');
      final restored = box.get('1')!;
      expect(restored.courseName, 'Mobile Computing');
      expect(restored.ownerUid, 'uid-1');
      expect(restored.day, DateTime.sunday);
      expect(restored.startMinutes, 540);
      expect(restored.endMinutes, 630);
      expect(restored.room, 'B-204');
    });

    test('edit and delete', () async {
      final box = await Hive.openBox<ClassSession>('schedule_test_2');
      await box.put('1', session());
      await box.put('1', box.get('1')!.copyWith(room: 'Lab 3'));
      expect(box.get('1')!.room, 'Lab 3');
      expect(box.length, 1);

      await box.delete('1');
      expect(box.isEmpty, isTrue);
    });
  });
}
