import 'package:flutter_test/flutter_test.dart';
import 'package:abhaya/main.dart';

void main() {
  testWidgets('Abhaya safety app initialization smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AbhayaShowcaseApp());

    // Verify the app starts successfully
    expect(find.byType(AbhayaShowcaseApp), findsOneWidget);

    // Let the splash screen timer settle and transition
    await tester.pump(const Duration(seconds: 4));
  });
}
