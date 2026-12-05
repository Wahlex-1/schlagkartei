import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/plots/plot.dart';

void main() {
  (bool, bool) of(FarmType f) => (f.vineyard, f.arable);

  test('a task is for the branch of its plots, else of its work type', () {
    expect(of(taskBranch([PlotKind.vineyard, PlotKind.vineyard], null)), (true, false));
    expect(of(taskBranch([PlotKind.arable], 'pruning')), (false, true));
    expect(of(taskBranch([PlotKind.vineyard, PlotKind.arable], null)), (true, true));
    expect(of(taskBranch([], 'pruning')), (true, false));
    expect(of(taskBranch([], 'arable_harvest')), (false, true));
    expect(of(taskBranch([], 'mulching')), (true, true));
  });

  test('the branch limits work types and plots', () {
    const vineyard = FarmType(vineyard: true, arable: false);
    expect(vineyard.showsWorkType('arable_harvest'), isFalse);
    expect(vineyard.showsWorkType('pruning'), isTrue);
    expect(vineyard.allows(PlotKind.arable), isFalse);
  });
}
