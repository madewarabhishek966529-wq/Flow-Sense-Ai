import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowsense_ai/main.dart';

void main() {
  testWidgets('FlowSense AI Smoke Test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: FlowSenseAiApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify splash or title text
    expect(find.textContaining('FlowSense'), findsWidgets);
  });
}
