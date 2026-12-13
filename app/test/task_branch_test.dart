import 'package:flutter_test/flutter_test.dart';
import 'package:schlagkartei/farm/farm_type.dart';
import 'package:schlagkartei/plots/plot.dart';
import 'package:schlagkartei/work/work_master.dart';

WorkTypeInfo _type(String? key, {WorkBranch? branch, WorkGroup? group}) => WorkTypeInfo(
  id: key ?? 'own',
  key: key,
  names: {'de': key ?? 'Eigene'},
  category: WorkCategory.machine,
  countsArea: true,
  active: true,
  version: 1,
  branch: branch,
  group: group,
);

void main() {
  (bool, bool) of(FarmType f) => (f.vineyard, f.arable);

  test('a task is for the branch of its plots, else of its work type', () {
    expect(of(taskBranch([PlotKind.vineyard, PlotKind.vineyard], null)), (true, false));
    expect(of(taskBranch([PlotKind.arable], _type('pruning'))), (false, true));
    expect(of(taskBranch([PlotKind.vineyard, PlotKind.arable], null)), (true, true));
    expect(of(taskBranch([], _type('pruning'))), (true, false));
    expect(of(taskBranch([], _type('arable_harvest'))), (false, true));
    expect(of(taskBranch([], _type('mulching'))), (true, true));
    expect(of(taskBranch([], _type('ploughing', branch: WorkBranch.arable))), (false, true));
  });

  test('the branch limits work types and plots', () {
    const vineyard = FarmType(vineyard: true, arable: false);
    const arable = FarmType(vineyard: false, arable: true);
    // Servers before ADR-097 send no branch: the fixed keys decide.
    expect(vineyard.showsWorkType(_type('arable_harvest')), isFalse);
    expect(vineyard.showsWorkType(_type('pruning')), isTrue);
    // With ADR-097 the server's branch decides, null is both.
    expect(vineyard.showsWorkType(_type('ploughing', branch: WorkBranch.arable)), isFalse);
    expect(arable.showsWorkType(_type('ploughing', branch: WorkBranch.arable)), isTrue);
    expect(arable.showsWorkType(_type('rotary_harrowing', group: WorkGroup.soil)), isTrue);
    expect(vineyard.showsWorkType(_type('rotary_harrowing', group: WorkGroup.soil)), isTrue);
    expect(arable.showsWorkType(_type(null)), isTrue);
    expect(vineyard.allows(PlotKind.arable), isFalse);
  });

  test('work types from the server carry group and branch', () {
    final t = WorkTypeInfo.fromJson({
      'id': 'x',
      'key': 'ploughing',
      'name_l10n': {'de': 'Pflügen'},
      'category': 'machine',
      'counts_area': true,
      'active': true,
      'version': 1,
      'work_group': 'soil',
      'branch': 'arable',
    });
    expect(t.group, WorkGroup.soil);
    expect(t.branch, WorkBranch.arable);
    final unknown = WorkTypeInfo.fromJson({
      'id': 'y',
      'name_l10n': {'de': 'Neu'},
      'category': 'manual',
      'counts_area': true,
      'active': true,
      'version': 1,
      'work_group': 'some_later_group',
    });
    expect(unknown.group, isNull);
  });
}
