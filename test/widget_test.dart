import 'package:flutter_test/flutter_test.dart';
import 'package:wassil_app/main.dart';

void main() {
  testWidgets('shows the Wassil customer splash screen', (tester) async {
    await tester.pumpWidget(const WassilApp());
    await tester.pump();

    expect(find.text('وصِل | WASSIL'), findsOneWidget);
    expect(find.text('مشوارك أسهل في الناصرية'), findsOneWidget);
  });
}
