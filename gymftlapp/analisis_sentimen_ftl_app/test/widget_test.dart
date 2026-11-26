import 'package:flutter_test/flutter_test.dart';
import 'package:analisis_sentimen_ftl_app/main.dart';

void main() {
  testWidgets('Render FtlSentimentApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FtlSentimentApp());
    expect(find.text('FTL GYM BEKASI'), findsOneWidget);
  });
}
