import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/widgets/user_avatar.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('shows initials when photoUrl is empty', (tester) async {
    await tester.pumpWidget(wrap(
      const UserAvatar(photoUrl: '', name: 'Mariam Hassan', radius: 40),
    ));
    expect(find.text('MH'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('uses a NetworkImage when a URL is given', (tester) async {
    await tester.pumpWidget(wrap(
      const UserAvatar(photoUrl: 'https://example.com/me.jpg', name: 'Ali'),
    ));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<NetworkImage>());
    expect((image.image as NetworkImage).url, 'https://example.com/me.jpg');
  });

  testWidgets('falls back to initials when the image fails to load',
      (tester) async {
    // In widget tests every HTTP request returns 400, so the image fails,
    // exactly like a broken link on a real phone.
    await tester.runAsync(() async {
      await tester.pumpWidget(wrap(
        const UserAvatar(
          photoUrl: 'https://example.com/broken.jpg',
          name: 'Nour Adel',
        ),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    expect(find.text('NA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('has an accessibility label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(
      const UserAvatar(photoUrl: '', name: 'Omar'),
    ));
    expect(find.bySemanticsLabel('Profile picture of Omar'), findsOneWidget);
    handle.dispose();
  });
}
