import 'package:flutter_test/flutter_test.dart';
import 'package:salat_app/main.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const SalatApp());
    expect(find.byType(SalatApp), findsOneWidget);
  });
}
