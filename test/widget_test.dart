import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test - MaterialApp cria sem erro', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Text('teste')),
    );
    expect(find.text('teste'), findsOneWidget);
  });
}
