import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_campus/app.dart';
import 'package:smart_campus/models/class_session.dart';
import 'package:smart_campus/screens/auth/login_screen.dart';
import 'package:smart_campus/screens/schedule/schedule_screen.dart';
import 'package:smart_campus/screens/settings/settings_screen.dart';
import 'package:smart_campus/services/auth_service.dart';
import 'package:smart_campus/services/schedule_repository.dart';
import 'package:smart_campus/services/settings_controller.dart';
import 'package:smart_campus/theme.dart';

import 'fake_auth_service.dart';

/// Small phone (360 x 640 dp) with the system font size doubled — the
/// hardest case for the "layout still works with a larger font" requirement.
void useSmallPhoneWithLargeText(WidgetTester tester, {double scale = 2.0}) {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3.0;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Widget app({
  required AuthService auth,
  required Widget home,
  List<SingleChildWidget> extra = const [],
}) {
  return MultiProvider(
    providers: [Provider<AuthService>.value(value: auth), ...extra],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: home,
      onGenerateRoute: onGenerateRoute,
    ),
  );
}

void main() {
  group('Login screen', () {
    testWidgets('fits a small phone at 200% font size', (tester) async {
      useSmallPhoneWithLargeText(tester);
      await tester.pumpWidget(app(auth: FakeAuthService(), home: const LoginScreen()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'no RenderFlex overflow');
      expect(find.text('Welcome back'), findsOneWidget);
    });

    testWidgets('validates empty fields before calling Firebase',
        (tester) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(app(auth: auth, home: const LoginScreen()));

      await tester.tap(find.byKey(const ValueKey('login-button')));
      await tester.pump();

      expect(find.text('Please enter your email.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);
      expect(auth.signInCalls, 0);
    });

    testWidgets('shows a clear message for wrong credentials', (tester) async {
      final auth = FakeAuthService(failWithCode: 'invalid-credential');
      await tester.pumpWidget(app(auth: auth, home: const LoginScreen()));

      await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'student@uni.edu.eg');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrongpass');
      await tester.tap(find.byKey(const ValueKey('login-button')));
      await tester.pumpAndSettle();

      expect(auth.signInCalls, 1);
      expect(find.byKey(const ValueKey('error-banner')), findsOneWidget);
      expect(find.textContaining('Incorrect email or password'), findsOneWidget);
    });
  });

  group('Register screen', () {
    testWidgets('fits at 200% font and reports "email already in use"',
        (tester) async {
      useSmallPhoneWithLargeText(tester);
      final auth = FakeAuthService(failWithCode: 'email-already-in-use');
      await tester.pumpWidget(app(auth: auth, home: const LoginScreen()));

      await tester.ensureVisible(find.text('Create an account'));
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Create your account'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Mariam Hassan');
      await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'mariam@uni.edu.eg');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'secret123');
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'secret123');

      final button = find.widgetWithText(FilledButton, 'Create account');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(auth.registerCalls, 1);
      expect(find.textContaining('already exists'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Schedule screen (Hive, offline)', () {
    late Directory dir;
    late ScheduleRepository repo;

    setUpAll(() async {
      dir = Directory.systemTemp.createTempSync('schedule_widget_test');
      Hive.init(dir.path);
      if (!Hive.isAdapterRegistered(ClassSessionAdapter.adapterTypeId)) {
        Hive.registerAdapter(ClassSessionAdapter());
      }
      repo = ScheduleRepository(
        await Hive.openBox<ClassSession>(ScheduleRepository.boxName),
      );
    });

    tearDownAll(() async {
      await Hive.close();
      dir.deleteSync(recursive: true);
    });

    testWidgets('lists only this student\'s classes, grouped by day, at 200% font',
        (tester) async {
      useSmallPhoneWithLargeText(tester);
      await tester.runAsync(() async {
        await repo.save(const ClassSession(
          id: 'a', ownerUid: 'me', courseName: 'Mobile Computing',
          day: DateTime.sunday, startMinutes: 540, endMinutes: 630, room: 'B-204',
        ));
        await repo.save(const ClassSession(
          id: 'b', ownerUid: 'me', courseName: 'Computer Networks',
          day: DateTime.saturday, startMinutes: 600, endMinutes: 690, room: 'Lab 3',
        ));
        await repo.save(const ClassSession(
          id: 'c', ownerUid: 'someone-else', courseName: 'Not Mine',
          day: DateTime.sunday, startMinutes: 600, endMinutes: 690, room: 'X',
        ));
      });

      await tester.pumpWidget(app(
        auth: FakeAuthService(),
        home: const ScheduleScreen(uid: 'me'),
        extra: [Provider<ScheduleRepository>.value(value: repo)],
      ));
      await tester.pumpAndSettle();

      // Saturday comes first, so Computer Networks is at the top.
      expect(find.text('Saturday'), findsOneWidget);
      expect(find.text('Computer Networks'), findsOneWidget);

      // At 200 % font, Sunday's class is below the fold: scroll to it.
      await tester.scrollUntilVisible(
        find.text('Mobile Computing'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Mobile Computing'), findsOneWidget);

      // Another student's class is never shown, even off-screen.
      expect(find.text('Not Mine', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Settings screen fits at 200% font', (tester) async {
    useSmallPhoneWithLargeText(tester);
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsController(await SharedPreferences.getInstance());

    await tester.pumpWidget(app(
      auth: FakeAuthService(),
      home: const SettingsScreen(),
      extra: [ChangeNotifierProvider<SettingsController>.value(value: settings)],
    ));
    await tester.pumpAndSettle();
    // The chips wrap onto new lines instead of going off-screen.
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(settings.themeMode, ThemeMode.dark);
    expect(tester.takeException(), isNull);
  });
}