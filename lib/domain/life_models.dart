enum EntryKind { income, expense }
class LedgerEntry {
  final String id, description;
  final int cents;
  final EntryKind kind;
  final DateTime date;
  LedgerEntry({required this.id, required this.description, required this.cents, required this.kind, required this.date}) {
    if (cents <= 0) throw ArgumentError.value(cents, 'cents');
  }
  int get signedCents => kind == EntryKind.income ? cents : -cents;
}
int balanceCents(Iterable<LedgerEntry> entries) => entries.fold(0, (sum, entry) => sum + entry.signedCents);
class LifeTask {
  final String id, title;
  final bool completed;
  const LifeTask({required this.id, required this.title, this.completed = false});
  LifeTask toggle() => LifeTask(id: id, title: title, completed: !completed);
}
