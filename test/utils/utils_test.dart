import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/utils/auth_errors.dart';
import 'package:smart_campus/utils/sync.dart';
import 'package:smart_campus/utils/validators.dart';

void main() {
  group('authErrorMessage', () {
    test('gives a clear message for the common failures', () {
      expect(authErrorMessage('email-already-in-use'),
          contains('already exists'));
      expect(authErrorMessage('wrong-password'), contains('Incorrect password'));
      expect(authErrorMessage('invalid-credential'),
          contains('Incorrect email or password'));
      expect(authErrorMessage('weak-password'), contains('too weak'));
      expect(authErrorMessage('network-request-failed'),
          contains('No internet'));
    });

    test('unknown codes still produce a readable message', () {
      expect(authErrorMessage('something-new'), contains('something-new'));
    });
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('student@uni.edu.eg'), isNull);
    });

    test('password needs 6+ characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('photo URL is optional but must be http(s)', () {
      expect(Validators.optionalImageUrl(''), isNull);
      expect(Validators.optionalImageUrl('https://x.io/a.png'), isNull);
      expect(Validators.optionalImageUrl('ftp://x.io/a.png'), isNotNull);
      expect(Validators.optionalImageUrl('hello'), isNotNull);
    });
  });

  group('initialsFor', () {
    test('uses first and second name', () {
      expect(initialsFor('Mariam Hassan'), 'MH');
      expect(initialsFor('  omar  khaled  ali '), 'OK');
    });

    test('single name gives one letter', () {
      expect(initialsFor('Ali'), 'A');
    });

    test('falls back to the email, then to "?"', () {
      expect(initialsFor('', fallbackEmail: 'nour.adel@uni.edu'), 'N');
      expect(initialsFor(''), '?');
    });

    test('works with Arabic names', () {
      expect(initialsFor('مريم حسن'), 'مح');
    });
  });

  group('awaitWrite', () {
    test('returns synced when the server answers', () async {
      expect(await awaitWrite(Future.value()), WriteResult.synced);
    });

    test('returns queuedOffline when the server does not answer in time',
        () async {
      final never = Completer<void>().future;
      expect(
        await awaitWrite(never, timeout: const Duration(milliseconds: 10)),
        WriteResult.queuedOffline,
      );
    });

    test('rethrows real errors', () async {
      expect(
        awaitWrite(Future.error(StateError('permission-denied'))),
        throwsA(isA<StateError>()),
      );
    });
  });

  test('relativeTime', () {
    final now = DateTime(2026, 12, 7, 18, 0);
    expect(relativeTime(now.subtract(const Duration(seconds: 20)), now: now),
        'just now');
    expect(relativeTime(now.subtract(const Duration(minutes: 5)), now: now),
        '5 min ago');
    expect(relativeTime(now.subtract(const Duration(hours: 3)), now: now),
        '3 h ago');
    expect(relativeTime(DateTime(2026, 12, 6, 9), now: now), 'Yesterday');
    expect(relativeTime(DateTime(2026, 11, 20), now: now), '20 Nov');
    expect(relativeTime(DateTime(2025, 11, 20), now: now), '20 Nov 2025');
  });
}
