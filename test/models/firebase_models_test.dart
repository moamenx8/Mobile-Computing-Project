import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/models/announcement.dart';
import 'package:smart_campus/models/app_user.dart';

void main() {
  group('Announcement.fromRtdb', () {
    test('parses an announcement written by the app', () {
      final a = Announcement.fromRtdb('-Nabc', {
        'title': ' Exam timetable ',
        'body': 'Published on the portal.',
        'timestamp': 1796630400000,
        'author': 'Student Affairs',
        'authorUid': 'uid-1',
      })!;
      expect(a.id, '-Nabc');
      expect(a.title, 'Exam timetable');
      expect(a.timestamp, DateTime.fromMillisecondsSinceEpoch(1796630400000));
      expect(a.isOwnedBy('uid-1'), isTrue);
      expect(a.isOwnedBy('uid-2'), isFalse);
    });

    test('accepts timestamps typed by hand in the Firebase console', () {
      expect(Announcement.parseTimestamp('1796630400000'),
          DateTime.fromMillisecondsSinceEpoch(1796630400000));
      expect(Announcement.parseTimestamp(1796630400000.0),
          DateTime.fromMillisecondsSinceEpoch(1796630400000));
      expect(Announcement.parseTimestamp('2026-12-07T10:00:00Z'),
          DateTime.utc(2026, 12, 7, 10).toLocal());
      expect(Announcement.parseTimestamp(null),
          DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('console posts without authorUid cannot be edited in the app', () {
      final a = Announcement.fromRtdb('1', {'title': 'Hi', 'body': 'x'})!;
      expect(a.isOwnedBy(''), isFalse);
      expect(a.isOwnedBy('uid-1'), isFalse);
    });

    test('returns null for values that are not objects', () {
      expect(Announcement.fromRtdb('x', 'just a string'), isNull);
      expect(Announcement.fromRtdb('x', null), isNull);
    });
  });

  group('AppUser', () {
    test('fromMap reads all four required fields', () {
      final created = DateTime(2026, 11, 1, 10);
      final u = AppUser.fromMap('uid-1', {
        'name': 'Mariam Hassan',
        'email': 'mariam@uni.edu.eg',
        'photoUrl': 'https://example.com/m.jpg',
        'createdAt': Timestamp.fromDate(created),
      });
      expect(u.uid, 'uid-1');
      expect(u.name, 'Mariam Hassan');
      expect(u.email, 'mariam@uni.edu.eg');
      expect(u.photoUrl, 'https://example.com/m.jpg');
      expect(u.createdAt, created);
    });

    test('pending server timestamp gives a null createdAt', () {
      final u = AppUser.fromMap('uid-1', {
        'name': 'A',
        'email': 'a@b.co',
        'photoUrl': '',
        'createdAt': null,
      });
      expect(u.createdAt, isNull);
    });

    test('toUpdateMap only contains the editable fields', () {
      final u = AppUser.fromMap('uid-1', {'name': 'A', 'email': 'a@b.co'})
          .copyWith(name: 'Ahmed', photoUrl: 'https://x.io/p.png');
      expect(u.toUpdateMap(), {'name': 'Ahmed', 'photoUrl': 'https://x.io/p.png'});
    });
  });
}
