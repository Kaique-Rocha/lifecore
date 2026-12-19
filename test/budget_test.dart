import 'package:flutter_test/flutter_test.dart';
import 'package:lifecore/domain/budget.dart';
void main() {
  test('reserves reduce available funds', () {
    final b = BudgetSnapshot(recordedBalanceCents:10000,reservedCents:7000);
    expect(b.availableCents,3000);
    expect(b.shortfallCents,0);
  });
  test('shortfall is explicit', () {
    final b = BudgetSnapshot(recordedBalanceCents:2000,reservedCents:7000);
    expect(b.availableCents,0);
    expect(b.shortfallCents,5000);
  });
}
