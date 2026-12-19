class DailyAction {
  final String id, title;
  final int priority, minutes;
  final bool completed;
  DailyAction({required this.id, required this.title, required this.priority, required this.minutes, this.completed = false}) {
    if (priority < 1 || priority > 5 || minutes <= 0) throw ArgumentError('Invalid priority or duration');
  }
}
List<DailyAction> buildDailyPlan(Iterable<DailyAction> actions, int availableMinutes) {
  if (availableMinutes < 0) throw ArgumentError('Negative time budget');
  final pending = actions.where((a) => !a.completed).toList()
    ..sort((a,b) { final p = b.priority.compareTo(a.priority); return p != 0 ? p : a.id.compareTo(b.id); });
  final result = <DailyAction>[];
  for (final action in pending) {
    if (action.minutes <= availableMinutes) {
      result.add(action);
      availableMinutes -= action.minutes;
    }
  }
  return result;
}
