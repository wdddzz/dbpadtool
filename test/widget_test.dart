import 'package:flutter_test/flutter_test.dart';
import 'package:db_tools_flutter/main.dart';

void main() {
  testWidgets('App loads without errors', (WidgetTester tester) async {
    await tester.pumpWidget(const DbToolsApp());
    expect(find.text('Connections'), findsOneWidget);
  });
}
