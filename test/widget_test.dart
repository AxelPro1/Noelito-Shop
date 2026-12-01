import 'package:flutter_test/flutter_test.dart';
import 'package:noelito_shop/main.dart';

void main() {
  testWidgets('Noelito Shop smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NoelitoShopApp());
    expect(find.textContaining('NOELITO SHOP'), findsOneWidget);
  });
}
