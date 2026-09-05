// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:healthmate/services/aud_api_client.dart';
import 'package:healthmate/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    final client = AudApiClient();
    await tester.pumpWidget(HealthMateApp(audClient: client));
    await tester.pump();
    expect(find.byType(HealthMateApp), findsOneWidget);
  });
}
