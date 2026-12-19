import 'life_models.dart';
class BudgetSnapshot {
  final int recordedBalanceCents, reservedCents;
  BudgetSnapshot({required this.recordedBalanceCents, required this.reservedCents}) {
    if (reservedCents < 0) throw ArgumentError('Negative reserve');
  }
  factory BudgetSnapshot.fromEntries(Iterable<LedgerEntry> entries, int reservedCents) =>
    BudgetSnapshot(recordedBalanceCents: balanceCents(entries), reservedCents: reservedCents);
  int get availableCents => recordedBalanceCents > reservedCents ? recordedBalanceCents - reservedCents : 0;
  int get shortfallCents => recordedBalanceCents < reservedCents ? reservedCents - recordedBalanceCents : 0;
}
