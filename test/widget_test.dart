import 'package:flutter_test/flutter_test.dart';
import 'package:wassil_app/main.dart';

void main() {
  test('discount codes calculate fares correctly', () {
    expect(fareAfterDiscount(5000, 'WASSIL30'), 3500);
    expect(fareAfterDiscount(5000, ' wassil1000 '), 4000);
    expect(fareAfterDiscount(500, 'WASSIL1000'), 0);
    expect(fareAfterDiscount(5000, 'INVALID'), 5000);
  });

  testWidgets('login is branded for customers only', (tester) async {
    await tester.pumpWidget(const WassilApp());

    expect(find.text('وصِل | WASSIL'), findsOneWidget);
    expect(find.text('ابدأ طلب رحلتك'), findsOneWidget);
    expect(find.text('كابتن'), findsNothing);
    expect(find.text('لوحة الإدارة'), findsNothing);
  });
}
