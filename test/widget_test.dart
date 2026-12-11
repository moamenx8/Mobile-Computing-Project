// Kept on purpose: `flutter create .` generates a default counter-app test
// here if this file is missing, and that test does not compile for this app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/widgets/setup_error_app.dart';

void main() {
  testWidgets('shows setup instructions when Firebase is not configured',
      (tester) async {
    await tester.pumpWidget(SetupErrorApp(error: UnsupportedError('test')));

    expect(find.text('Firebase is not configured'), findsOneWidget);
    expect(find.textContaining('Run these commands'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
