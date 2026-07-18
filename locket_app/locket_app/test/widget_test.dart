import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:locket_app/main.dart';

void main() {
  testWidgets('Locket app shows login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const LocketApp());

    expect(find.text('Locket'), findsOneWidget);
    expect(find.byType(EditableText), findsNWidgets(2));
  });
}
