
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';

void main() {
  testWidgets('Smart Prescription AI opens successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SmartPrescriptionApp());

    expect(find.text('Trang chủ'), findsOneWidget);
  });
}
