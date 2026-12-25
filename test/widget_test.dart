// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:framgo/main.dart';

void main() {
  testWidgets('FramgoApp loads without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const FramgoApp());
    // Wait for async asset/template loading if needed
    await tester.pump();
    expect(find.byType(FramgoApp), findsOneWidget);
  });
}
