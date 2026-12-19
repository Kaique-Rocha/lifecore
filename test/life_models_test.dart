import 'package:flutter_test/flutter_test.dart';
import 'package:lifecore/domain/life_models.dart';
void main() {
  test('ledger uses integer cents and signed amounts', () {
    final date = DateTime(2026, 12, 19);
    expect(balanceCents([
      LedgerEntry(id: '1', description: 'Income', cents: 10000, kind: EntryKind.income, date: date),
      LedgerEntry(id: '2', description: 'Expense', cents: 2500, kind: EntryKind.expense, date: date),
    ]), 7500);
    expect(() => LedgerEntry(id: '3', description: 'Invalid', cents: 0, kind: EntryKind.expense, date: date), throwsArgumentError);
  });
  test('task toggle preserves identity', () {
    final task = LifeTask(id: '1', title: 'Example');
    expect(task.toggle().completed, true);
    expect(task.toggle().id, task.id);
  });
}
