import 'package:flutter_test/flutter_test.dart';
import 'package:lifecore/domain/daily_plan.dart';
void main() {
  test('respects time budget, priority and completed status', () {
    final plan = buildDailyPlan([
      DailyAction(id:'1',title:'Study',priority:3,minutes:20),
      DailyAction(id:'2',title:'Essential',priority:5,minutes:30),
      DailyAction(id:'3',title:'Done',priority:5,minutes:10,completed:true),
    ], 40);
    expect(plan.map((a)=>a.id).toList(), ['2']);
  });
  test('zero time yields empty plan', () {
    expect(buildDailyPlan([],0), isEmpty);
  });
}
