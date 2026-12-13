import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';

String workCategoryText(AppLocalizations l10n, WorkCategory c) => switch (c) {
  WorkCategory.manual => l10n.workCategoryManual,
  WorkCategory.machine => l10n.workCategoryMachine,
  WorkCategory.spray => l10n.workCategorySpray,
  WorkCategory.harvest => l10n.workCategoryHarvest,
  WorkCategory.other => l10n.workCategoryOther,
};

String machineKindText(AppLocalizations l10n, MachineKind? k) => switch (k) {
  MachineKind.tractor => l10n.machineKindTractor,
  MachineKind.implement => l10n.machineKindImplement,
  MachineKind.sprayer => l10n.machineKindSprayer,
  MachineKind.harvester => l10n.machineKindHarvester,
  MachineKind.vehicle => l10n.machineKindVehicle,
  MachineKind.other => l10n.machineKindOther,
  null => l10n.machineKindNone,
};

String workGroupText(AppLocalizations l10n, WorkGroup? g) => switch (g) {
  WorkGroup.pruning => l10n.workGroupPruning,
  WorkGroup.canopy => l10n.workGroupCanopy,
  WorkGroup.vintage => l10n.workGroupVintage,
  WorkGroup.soil => l10n.workGroupSoil,
  WorkGroup.sowing => l10n.workGroupSowing,
  WorkGroup.protection => l10n.workGroupProtection,
  WorkGroup.fertilising => l10n.workGroupFertilising,
  WorkGroup.establishment => l10n.workGroupEstablishment,
  WorkGroup.harvest => l10n.workGroupHarvest,
  WorkGroup.general => l10n.workGroupGeneral,
  null => l10n.workGroupOwn,
};

String workBranchText(AppLocalizations l10n, WorkBranch? b) => switch (b) {
  WorkBranch.vineyard => l10n.farmTypeVineyard,
  WorkBranch.arable => l10n.farmTypeArable,
  null => l10n.farmTypeBoth,
};
