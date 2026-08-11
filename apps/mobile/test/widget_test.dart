// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_control/src/test_media_repository.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('MySphere app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mediaRepositoryProvider.overrideWith((ref) => TestMediaRepository()),
        ],
        child: const MySphereApp(),
      ),
    );

    // Wait for the widget to build
    await tester.pump();

    // Verify that the app loads with the correct title
    expect(find.text('MySphere Mobile'), findsOneWidget);
  });
}
