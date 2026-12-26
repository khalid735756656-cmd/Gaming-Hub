import 'package:flutter_test/flutter_test.dart';
import 'package:gaming_hub/main.dart';

void main() {
  testWidgets('shows the Gaming Hub login screen', (tester) async {
    await tester.pumpWidget(const GamingHub());

    expect(find.text('Gaming Hub'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
    expect(find.text('ليس لديك حساب؟ أنشئ حساباً'), findsOneWidget);
  });
}
