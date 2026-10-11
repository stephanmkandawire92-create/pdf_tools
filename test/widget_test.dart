import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf_tools/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('PDF Studio App smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    // Build our app and trigger a frame.
    await tester.pumpWidget(const PdfStudioApp());
    await tester.pumpAndSettle();

    // Verify that app title and search bar exist.
    expect(find.text('PDF Studio'), findsWidgets);
    expect(find.byType(TextField), findsOneWidget);
  });
}
