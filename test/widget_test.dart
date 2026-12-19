import 'package:flutter_test/flutter_test.dart';
import 'package:lifecore/main.dart';
void main() {
  testWidgets('Dashboard identifies unavailable data', (tester) async {
    await tester.pumpWidget(const LifeCore());
    expect(find.text('LifeCore'), findsOneWidget);
    expect(find.text('Nenhuma fonte de dados conectada.'), findsOneWidget);
    await tester.tap(find.text('Finanças'));
    await tester.pumpAndSettle();
    expect(find.text('Implementação pendente'), findsOneWidget);
  });
}
